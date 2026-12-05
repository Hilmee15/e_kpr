package category

import (
	"net/http"
	"strconv"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	admin := func(f http.HandlerFunc) http.Handler { return httpx.RequireAdmin(f) }

	mux.HandleFunc("GET /api/categories", h.listActive)
	mux.Handle("GET /api/admin/categories", admin(h.listAll))
	mux.Handle("POST /api/admin/categories", admin(h.create))
	mux.Handle("PUT /api/admin/categories/{id}", admin(h.update))
	mux.Handle("DELETE /api/admin/categories/{id}", admin(h.delete))
}

func (h *Handler) listActive(w http.ResponseWriter, r *http.Request) { h.list(w, r, true) }
func (h *Handler) listAll(w http.ResponseWriter, r *http.Request)    { h.list(w, r, false) }

func (h *Handler) list(w http.ResponseWriter, r *http.Request, onlyActive bool) {
	list, err := h.Store.List(r.Context(), onlyActive)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, list)
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request) {
	var in Input
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	id, err := h.Store.Create(r.Context(), in)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusCreated, map[string]string{"id": strconv.FormatInt(id, 10)})
}

func (h *Handler) update(w http.ResponseWriter, r *http.Request) {
	id, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in Input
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
