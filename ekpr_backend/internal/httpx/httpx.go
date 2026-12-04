package httpx

import (
	"context"
	"ekpr-backend/internal/apperr"
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strconv"
	"time"
)

func JSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

func Error(w http.ResponseWriter, status int, msg string) {
	JSON(w, status, map[string]string{"error": msg})
}

func Decode(w http.ResponseWriter, r *http.Request, dst any) bool {
	r.Body = http.MaxBytesReader(w, r.Body, 1<<20)
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	if err := dec.Decode(dst); err != nil {
		Error(w, http.StatusBadRequest, "body JSON tidak valid")
		return false
	}
	return true
}

func PathID(r *http.Request, name string) (int64, bool) {
	id, err := strconv.ParseInt(r.PathValue(name), 10, 64)
	return id, err == nil && id > 0
}

// ---- auth contract (the teammate fills Claims, you only read it) ----
type Claims struct {
	UserID int64
	Role   string // "user" | "admin"
}
type ctxKey struct{}

func WithClaims(ctx context.Context, c Claims) context.Context {
	return context.WithValue(ctx, ctxKey{}, c)
}
func ClaimsFrom(ctx context.Context) (Claims, bool) {
	c, ok := ctx.Value(ctxKey{}).(Claims)
	return c, ok
}

func RequireLogin(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if _, ok := ClaimsFrom(r.Context()); !ok {
			Error(w, http.StatusUnauthorized, "harus login")
			return
		}
		next.ServeHTTP(w, r)
	})
}
func RequireAdmin(next http.Handler) http.Handler {
	return RequireLogin(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if c, _ := ClaimsFrom(r.Context()); c.Role != "admin" {
			Error(w, http.StatusForbidden, "khusus admin")
			return
		}
		next.ServeHTTP(w, r)
	}))
}

// DEV ONLY: reads X-User-ID and X-Role headers. Replace with the real JWT middleware.
func DevAuth(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if id, err := strconv.ParseInt(r.Header.Get("X-User-ID"), 10, 64); err == nil {
			role := r.Header.Get("X-Role")
			if role == "" {
				role = "user"
			}
			r = r.WithContext(WithClaims(r.Context(), Claims{UserID: id, Role: role}))
		}
		next.ServeHTTP(w, r)
	})
}

// ---- middleware ----
func Recover(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		defer func() {
			if rec := recover(); rec != nil {
				log.Printf("panic: %v", rec)
				Error(w, http.StatusInternalServerError, "kesalahan server")
			}
		}()
		next.ServeHTTP(w, r)
	})
}
func Logger(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		t := time.Now()
		next.ServeHTTP(w, r)
		log.Printf("%s %s %v", r.Method, r.URL.Path, time.Since(t))
	})
}
func CORS(next http.Handler) http.Handler { // needed for Flutter web
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("Access-Control-Allow-Origin", "*")
		h.Set("Access-Control-Allow-Headers", "Content-Type, Authorization, X-User-ID, X-Role")
		h.Set("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

// Fail maps a store error to the right HTTP status. Handlers call it on any error.
func Fail(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, apperr.ErrNotFound):
		Error(w, http.StatusNotFound, "data tidak ditemukan")
	case errors.Is(err, apperr.ErrDuplicate):
		Error(w, http.StatusConflict, "data sudah ada")
	default:
		log.Printf("error: %v", err)
		Error(w, http.StatusInternalServerError, "terjadi kesalahan server")
	}
}
