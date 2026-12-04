package home

import (
	"net/http"

	"ekpr-backend/internal/bank"
	"ekpr-backend/internal/content"
	"ekpr-backend/internal/httpx"
)

type Handler struct {
	Content *content.Store
	Banks   *bank.Store
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("GET /api/home", h.get)
}

// get returns what the homepage needs in one request: 3 latest articles,
// 6 featured glossary terms, and the bank list.
func (h *Handler) get(w http.ResponseWriter, r *http.Request) {
	ctx := r.Context()
	artikel, err := h.Content.ListArticles(ctx, 3)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	istilah, err := h.Content.FeaturedTerms(ctx, 6)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	banks, err := h.Banks.List(ctx)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, map[string]any{
		"artikel": artikel,
		"istilah": istilah,
		"bank":    banks,
	})
}
