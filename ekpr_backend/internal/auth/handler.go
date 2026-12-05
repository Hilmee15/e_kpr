package auth

import (
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"net/http"
	"time"

	"golang.org/x/crypto/bcrypt"

	"ekpr-backend/internal/apperr"
	"ekpr-backend/internal/httpx"
)

type Handler struct {
	Store  *Store
	Secret []byte
	// ReturnResetToken puts the reset token in the forgot-password response
	// instead of sending it by email: dev-only, gated by RESET_TOKEN_DEV_MODE.
	ReturnResetToken bool
	// Limit throttles these unauthenticated endpoints per client IP.
	Limit func(http.Handler) http.Handler
}

func (h *Handler) Register(mux *http.ServeMux) {
	reg := func(pattern string, f http.HandlerFunc) {
		if h.Limit != nil {
			mux.Handle(pattern, h.Limit(f))
			return
		}
		mux.HandleFunc(pattern, f)
	}
	reg("POST /api/auth/register", h.register)
	reg("POST /api/auth/login", h.login)
	reg("POST /api/auth/forgot", h.forgot)
	reg("POST /api/auth/reset", h.reset)
}

// dummyHash keeps the login timing the same for unknown emails, so response
// time cannot be used to tell which emails exist.
var dummyHash = []byte("$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy")

func (h *Handler) register(w http.ResponseWriter, r *http.Request) {
	var in RegisterInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(in.Password), bcrypt.DefaultCost)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	id, err := h.Store.Create(r.Context(), in.Nama, in.Email, in.Hp, string(hash))
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	h.respondToken(w, http.StatusCreated, id, "user", in.Nama, in.Email, in.Hp)
}

func (h *Handler) login(w http.ResponseWriter, r *http.Request) {
	var in LoginInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	a, err := h.Store.ByEmail(r.Context(), in.Email)
	if errors.Is(err, apperr.ErrNotFound) {
		// Spend the same bcrypt work as the found-user path before answering.
		_ = bcrypt.CompareHashAndPassword(dummyHash, []byte(in.Password))
		httpx.Error(w, http.StatusUnauthorized, "email atau password salah")
		return
	}
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if err := bcrypt.CompareHashAndPassword([]byte(a.passwordHash), []byte(in.Password)); err != nil {
		httpx.Error(w, http.StatusUnauthorized, "email atau password salah")
		return
	}
	if a.blockedNow() {
		httpx.Error(w, http.StatusForbidden, "akun diblokir, hubungi admin")
		return
	}
	h.respondToken(w, http.StatusOK, a.ID, a.Role, a.Nama, a.Email, a.HP)
}

func (h *Handler) forgot(w http.ResponseWriter, r *http.Request) {
	var in ForgotInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	// The response never says whether the email exists, so the endpoint
	// cannot be used to enumerate accounts.
	body := map[string]string{"pesan": "jika email terdaftar, instruksi reset sudah dikirim"}
	a, err := h.Store.ByEmail(r.Context(), in.Email)
	if err == nil && !a.blockedNow() {
		if token, tokenErr := newResetToken(); tokenErr == nil {
			sum := sha256.Sum256([]byte(token))
			expires := time.Now().Add(30 * time.Minute)
			if storeErr := h.Store.CreateReset(r.Context(), a.ID, hex.EncodeToString(sum[:]), expires); storeErr == nil && h.ReturnResetToken {
				body["resetToken"] = token
			}
		}
	}
	httpx.JSON(w, http.StatusOK, body)
}

func (h *Handler) reset(w http.ResponseWriter, r *http.Request) {
	var in ResetInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	sum := sha256.Sum256([]byte(in.Token))
	resetID, userID, err := h.Store.ValidReset(r.Context(), hex.EncodeToString(sum[:]))
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(in.Password), bcrypt.DefaultCost)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if err := h.Store.ResetPassword(r.Context(), resetID, userID, string(hash)); err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]string{"pesan": "password sudah direset, silakan login"})
}

// respondToken issues the JWT and writes the standard login payload.
func (h *Handler) respondToken(w http.ResponseWriter, code int, id int64, role, nama, email, hp string) {
	token, err := httpx.IssueToken(h.Secret, httpx.Claims{UserID: id, Role: role})
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, code, map[string]any{
		"token": token,
		"user":  User{ID: id, Nama: nama, Email: email, HP: hp, Role: role},
	})
}

// newResetToken returns 256 bits of randomness as hex. Only its SHA-256 is
// stored, so a DB dump cannot be replayed as a reset link.
func newResetToken() (string, error) {
	buf := make([]byte, 32)
	if _, err := rand.Read(buf); err != nil {
		return "", err
	}
	return hex.EncodeToString(buf), nil
}
