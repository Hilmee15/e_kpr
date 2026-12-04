package httpx

import (
	"database/sql"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

const tokenTTL = 24 * time.Hour

// IssueToken signs the claims as an HS256 JWT with a 24h expiry.
func IssueToken(secret []byte, c Claims) (string, error) {
	t := jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.MapClaims{
		"sub":  strconv.FormatInt(c.UserID, 10),
		"role": c.Role,
		"iat":  jwt.NewNumericDate(time.Now()),
		"exp":  jwt.NewNumericDate(time.Now().Add(tokenTTL)),
	})
	return t.SignedString(secret)
}

// Auth mengisi Claims dari header Authorization bearer; request tanpa
// kredensial tetap lolos, jalur terproteksi ditangani RequireLogin.
func Auth(db *sql.DB, secret []byte) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			raw := r.Header.Get("Authorization")
			if !strings.HasPrefix(raw, "Bearer ") {
				next.ServeHTTP(w, r)
				return
			}
			userID, issuedAt, ok := parseToken(secret, strings.TrimPrefix(raw, "Bearer "))
			if !ok {
				next.ServeHTTP(w, r)
				return
			}
			// Sumber kebenaran adalah DB: token tidak dipercaya untuk role,
			// banned/suspend ditolak, dan sesi sebelum ganti password dicabut.
			role, state := userState(db, userID, issuedAt)
			switch state {
			case stateBlocked:
				Error(w, http.StatusForbidden, "akun diblokir, hubungi admin")
				return
			case stateOK:
				r = r.WithContext(WithClaims(r.Context(), Claims{UserID: userID, Role: role}))
			}
			next.ServeHTTP(w, r)
		})
	}
}

func parseToken(secret []byte, raw string) (userID int64, issuedAt time.Time, ok bool) {
	tok, err := jwt.Parse(raw, func(t *jwt.Token) (any, error) {
		return secret, nil
	}, jwt.WithValidMethods([]string{"HS256"}), jwt.WithExpirationRequired())
	if err != nil || !tok.Valid {
		return 0, time.Time{}, false
	}
	mc, isMap := tok.Claims.(jwt.MapClaims)
	if !isMap {
		return 0, time.Time{}, false
	}
	sub, isStr := mc["sub"].(string)
	if !isStr {
		return 0, time.Time{}, false
	}
	id, err := strconv.ParseInt(sub, 10, 64)
	if err != nil || id <= 0 {
		return 0, time.Time{}, false
	}
	if iat, err := mc.GetIssuedAt(); err == nil && iat != nil {
		issuedAt = iat.Time
	}
	return id, issuedAt, true
}

type userStatus int

const (
	stateOK userStatus = iota
	stateBlocked
	stateUnknown
)

// userState: blocked = banned/suspend aktif; unknown = baris tidak ada,
// error DB, atau token terbit sebelum pergantian password terakhir
// (sesi dicabut) — semua lolos tanpa claims sehingga jalur terproteksi
// menjawab 401.
func userState(db *sql.DB, userID int64, issuedAt time.Time) (string, userStatus) {
	var (
		isAdmin     bool
		status      string
		untilNull   sql.NullTime
		changedNull sql.NullTime
	)
	err := db.QueryRow(`
		SELECT is_admin, status, suspended_until, password_changed_at
		FROM users WHERE id = $1`, userID).
		Scan(&isAdmin, &status, &untilNull, &changedNull)
	if err != nil {
		return "", stateUnknown
	}
	if status == "banned" ||
		(status == "suspended" && (!untilNull.Valid || untilNull.Time.After(time.Now()))) {
		return "", stateBlocked
	}
	if changedNull.Valid && issuedAt.Before(changedNull.Time) {
		return "", stateUnknown
	}
	if isAdmin {
		return "admin", stateOK
	}
	return "user", stateOK
}
