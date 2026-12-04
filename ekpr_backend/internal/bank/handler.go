package bank

import (
	"net/http"
	"strconv"

	"ekpr-backend/internal/httpx"
)

type Handler struct{ Store *Store }

func (h *Handler) Register(mux *http.ServeMux) {
	admin := func(f http.HandlerFunc) http.Handler { return httpx.RequireAdmin(f) }

	mux.HandleFunc("GET /api/banks", h.list)
	mux.Handle("POST /api/admin/banks", admin(h.create))
	mux.Handle("PUT /api/admin/banks/{id}", admin(h.update))
	mux.Handle("DELETE /api/admin/banks/{id}", admin(h.delete))
	mux.Handle("POST /api/admin/banks/{id}/products", admin(h.addProduct))
	mux.Handle("PUT /api/admin/banks/{id}/products/{pid}", admin(h.updateProduct))
	mux.Handle("DELETE /api/admin/banks/{id}/products/{pid}", admin(h.deleteProduct))
}

func (h *Handler) list(w http.ResponseWriter, r *http.Request) {
	banks, err := h.Store.List(r.Context())
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, banks)
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request) {
	var in BankInput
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
	var in BankInput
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

func (h *Handler) addProduct(w http.ResponseWriter, r *http.Request) {
	bankID, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in ProductInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	id, err := h.Store.AddProduct(r.Context(), bankID, in)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusCreated, map[string]string{"id": strconv.FormatInt(id, 10)})
}

func (h *Handler) updateProduct(w http.ResponseWriter, r *http.Request) {
	bankID, ok1 := httpx.PathID(r, "id")
	productID, ok2 := httpx.PathID(r, "pid")
	if !ok1 || !ok2 {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in ProductInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.UpdateProduct(r.Context(), bankID, productID, in); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *Handler) deleteProduct(w http.ResponseWriter, r *http.Request) {
	bankID, ok1 := httpx.PathID(r, "id")
	productID, ok2 := httpx.PathID(r, "pid")
	if !ok1 || !ok2 {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	if err := h.Store.DeleteProduct(r.Context(), bankID, productID); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
