package checklist

import (
	"net/http"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /api/checklists", h.all)
	mux.HandleFunc("GET /api/checklists/{jenis}", h.get)
	mux.Handle("PUT /api/admin/checklists/{jenis}", httpx.RequireAdmin(http.HandlerFunc(h.replace)))
}

func (h *Handler) all(w http.ResponseWriter, r *http.Request) {
	m, err := h.Store.All(r.Context())
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, m)
}

func (h *Handler) get(w http.ResponseWriter, r *http.Request) {
	jenis := r.PathValue("jenis")
	if !ValidJenis(jenis) {
		httpx.Error(w, http.StatusNotFound, "jenis KPR tidak dikenal")
		return
	}
	list, err := h.Store.Get(r.Context(), jenis)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{"jenis": jenis, "dokumen": list})
}

func (h *Handler) replace(w http.ResponseWriter, r *http.Request) {
	jenis := r.PathValue("jenis")
	if !ValidJenis(jenis) {
		httpx.Error(w, http.StatusNotFound, "jenis KPR tidak dikenal")
		return
	}
	var in ReplaceInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.Replace(r.Context(), jenis, in.Dokumen); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
