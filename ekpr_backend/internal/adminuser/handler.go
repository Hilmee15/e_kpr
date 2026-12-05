package adminuser

import (
	"net/http"
	"strconv"
	"strings"
	"time"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	admin := func(f http.HandlerFunc) http.Handler { return httpx.RequireAdmin(f) }
	mux.Handle("GET /api/admin/users", admin(h.list))
	mux.Handle("PATCH /api/admin/users/{id}/status", admin(h.setStatus))
	mux.Handle("PATCH /api/admin/users/{id}", admin(h.update))
	mux.Handle("DELETE /api/admin/users/{id}", admin(h.delete))
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	q := r.URL.Query()
	status := q.Get("status")
	if status != "" && status != Active && status != Suspended && status != Banned {
		httpx.Error(w, http.StatusBadRequest, "status tidak dikenal")
		return
	}
	page, _ := strconv.Atoi(q.Get("page"))
	if page < 1 {
		page = 1
	}
	size, _ := strconv.Atoi(q.Get("size"))
	if size < 1 || size > 100 {
		size = 20
	}
	// clamp keeps (page-1)*size from overflowing int64 on absurd page values
	const maxPage = 1_000_000
	if page > maxPage {
		page = maxPage
	}

	users, total, err := h.Store.List(r.Context(), status, strings.TrimSpace(q.Get("q")), size, (page-1)*size)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{
		"users": users, "total": total, "page": page, "size": size,
	})
}

func (h *Handler) setStatus(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in StatusInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(time.Now()); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.SetStatus(r.Context(), id, in); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *Handler) update(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in EditInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.Update(r.Context(), id, in); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *Handler) delete(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	if err := h.Store.Delete(r.Context(), id); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
