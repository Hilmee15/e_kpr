package verification

import (
	"errors"
	"net/http"
	"os"
	"path/filepath"

	"ekpr-backend/internal/files"
	"ekpr-backend/internal/httpx"
	"ekpr-backend/internal/notification"
)

type Handler struct {
	Store  *Store
	Files  *files.Handler
	Notify *notification.Store
	Dir    string
}

func (h *Handler) Register(mux *http.ServeMux) {
	login := func(f http.HandlerFunc) http.Handler { return httpx.RequireLogin(f) }
	admin := func(f http.HandlerFunc) http.Handler { return httpx.RequireAdmin(f) }

	mux.Handle("POST /api/me/verification", login(h.submit))
	mux.Handle("GET /api/me/verification", login(h.mine))
	mux.Handle("GET /api/admin/verifications", admin(h.list))
	mux.Handle("PATCH /api/admin/verifications/{id}", admin(h.decide))
}

func (h *Handler) submit(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	// Tolak sebelum menulis berkas ke disk, supaya penolakan tidak meninggalkan
	// berkas yatim di UPLOAD_DIR.
	status, ada, err := h.Store.StatusOf(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if ada && status != "ditolak" {
		httpx.Error(w, http.StatusConflict, "verifikasi sudah menunggu atau lolos")
		return
	}
	ktpName, err := files.Save(w, r, "ktp", h.Dir)
	if err != nil {
		uploadError(w, err, "foto KTP")
		return
	}
	selfieName, err := files.Save(w, r, "selfie", h.Dir)
	if err != nil {
		os.Remove(filepath.Join(h.Dir, ktpName))
		uploadError(w, err, "foto selfie")
		return
	}
	if _, err := h.Store.Submit(r.Context(), claims.UserID, ktpName, selfieName); err != nil {
		os.Remove(filepath.Join(h.Dir, ktpName))
		os.Remove(filepath.Join(h.Dir, selfieName))
		httpx.Fail(w, err)
		return
	}
	v, _, err := h.Store.Get(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusCreated, v)
}

func (h *Handler) mine(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	v, exists, err := h.Store.Get(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if !exists {
		httpx.JSON(w, http.StatusOK, map[string]any{"status": "belum"})
		return
	}
	httpx.JSON(w, http.StatusOK, v)
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	rows, err := h.Store.List(r.Context(), r.URL.Query().Get("status"))
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, rows)
}

func (h *Handler) decide(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in DecisionInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.Decide(r.Context(), id, in.Status, in.AdminNote); err != nil {
		httpx.Fail(w, err)
		return
	}
	if userID, _, err := h.Store.OwnerOf(r.Context(), id); err == nil {
		if in.Status == "lolos" {
			h.Notify.Notify(r.Context(), userID,
				"Verifikasi identitas lolos",
				"Identitasmu sudah terverifikasi. Kamu bisa lanjut mengajukan KPR.")
		} else {
			h.Notify.Notify(r.Context(), userID,
				"Verifikasi identitas ditolak",
				"Periksa catatan admin, lalu ajukan ulang: "+in.AdminNote)
		}
	}
	w.WriteHeader(http.StatusNoContent)
}

// uploadError maps files package errors to the right status code.
func uploadError(w http.ResponseWriter, err error, field string) {
	switch {
	case errors.Is(err, files.ErrNoFile):
		httpx.Error(w, http.StatusBadRequest, field+" wajib diunggah")
	case errors.Is(err, files.ErrTooLarge):
		httpx.Error(w, http.StatusRequestEntityTooLarge, "ukuran file maksimal 5 MB")
	case errors.Is(err, files.ErrBadType):
		httpx.Error(w, http.StatusBadRequest, field+" harus JPG, PNG, atau WebP")
	default:
		httpx.Fail(w, err)
	}
}
