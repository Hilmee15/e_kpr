package profile

import (
	"net/http"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	login := func(f http.HandlerFunc) http.Handler { return httpx.RequireLogin(f) }
	mux.Handle("GET /api/me/profile", login(h.get))
	mux.Handle("PUT /api/me/profile", login(h.update))
}

func (h *Handler) get(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context()) // RequireLogin guarantees it exists
	p, err := h.Store.Get(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, p)
}

func (h *Handler) update(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	var in UpdateInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.Update(r.Context(), claims.UserID, in); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
