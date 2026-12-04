package notification

import (
	"net/http"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /api/me/notifications", httpx.RequireLogin(http.HandlerFunc(h.list)))
	mux.Handle("PATCH /api/me/notifications/{id}/read",
		httpx.RequireLogin(http.HandlerFunc(h.markRead)))
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	items, err := h.Store.List(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, items)
}

func (h *Handler) markRead(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	claims, _ := httpx.ClaimsFrom(r.Context())
	if err := h.Store.MarkRead(r.Context(), claims.UserID, id); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
