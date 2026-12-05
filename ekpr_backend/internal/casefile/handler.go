package casefile

import (
	"errors"
	"net/http"
	"os"
	"path/filepath"

	"ekpr-backend/internal/apperr"
	"ekpr-backend/internal/checklist"
	"ekpr-backend/internal/files"
	"ekpr-backend/internal/httpx"
	"ekpr-backend/internal/notification"
)

type Handler struct {
	Store      *Store
	Checklists *checklist.Store
	Notify     *notification.Store
	Dir        string
}

func (h *Handler) Register(mux *http.ServeMux) {
	login := func(f http.HandlerFunc) http.Handler { return httpx.RequireLogin(f) }
	admin := func(f http.HandlerFunc) http.Handler { return httpx.RequireAdmin(f) }

	mux.Handle("POST /api/me/cases", login(h.create))
	mux.Handle("GET /api/me/cases", login(h.listMine))
	mux.Handle("GET /api/me/cases/{id}", login(h.detail))
	mux.Handle("POST /api/me/cases/{id}/documents/{docId}", login(h.uploadDoc))

	mux.Handle("GET /api/admin/cases", admin(h.listAll))
	mux.Handle("GET /api/admin/cases/{id}", admin(h.adminDetail))
	mux.Handle("PATCH /api/admin/cases/{id}/documents/{docId}", admin(h.decideDoc))
	mux.Handle("PATCH /api/admin/cases/{id}/stage", admin(h.setStage))
}

func (h *Handler) create(w http.ResponseWriter, r *http.Request) {
	var in CreateInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	docNames, err := h.Checklists.Get(r.Context(), in.Jenis)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if len(docNames) == 0 {
		httpx.Error(w, http.StatusBadRequest, "checklist untuk jenis ini kosong")
		return
	}
	claims, _ := httpx.ClaimsFrom(r.Context())
	c, err := h.Store.CreateWithDocuments(r.Context(), claims.UserID, in, docNames)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	h.Notify.Notify(r.Context(), claims.UserID,
		"Pengajuan dibuat",
		"Pengajuan "+c.Ref+" masuk tahap verifikasi dokumen.")
	httpx.JSON(w, http.StatusCreated, c)
}

func (h *Handler) listMine(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	cases, err := h.Store.List(r.Context(), claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, cases)
}

// detail loads the case with ownership checked, then attaches documents.
func (h *Handler) detail(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	c, docs, err := h.ownCase(r, claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	c.Dokumen = docs
	httpx.JSON(w, http.StatusOK, c)
}

func (h *Handler) uploadDoc(w http.ResponseWriter, r *http.Request) {
	claims, _ := httpx.ClaimsFrom(r.Context())
	caseID, docID, ok := caseDocIDs(r)
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	// Ownership check first, so a wrong case id and someone else's case
	// answer exactly the same.
	_, docs, err := h.ownCase(r, claims.UserID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	var doc *Document
	for i := range docs {
		if docs[i].ID == docID {
			doc = &docs[i]
			break
		}
	}
	if doc == nil {
		httpx.Error(w, http.StatusNotFound, "dokumen tidak ditemukan")
		return
	}
	if doc.Status == "lolos" {
		httpx.Error(w, http.StatusConflict, "dokumen sudah lolos verifikasi")
		return
	}
	name, err := files.Save(w, r, "file", h.Dir)
	if err != nil {
		uploadError(w, err)
		return
	}
	if err := h.Store.UploadDoc(r.Context(), caseID, docID, name); err != nil {
		// jangan tinggalkan berkas yatim saat guard DB menolak
		os.Remove(filepath.Join(h.Dir, name))
		httpx.Fail(w, err)
		return
	}
	c, _, err := h.Store.Get(r.Context(), claims.UserID, caseID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, c)
}

func (h *Handler) listAll(w http.ResponseWriter, r *http.Request) {
	rows, err := h.Store.ListAll(r.Context())
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	httpx.JSON(w, http.StatusOK, rows)
}

func (h *Handler) adminDetail(w http.ResponseWriter, r *http.Request) {
	caseID, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	c, docs, err := h.Store.Get(r.Context(), 0, caseID)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	c.Dokumen = docs
	httpx.JSON(w, http.StatusOK, c)
}

func (h *Handler) decideDoc(w http.ResponseWriter, r *http.Request) {
	caseID, docID, ok := caseDocIDs(r)
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in DocumentDecisionInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	userID, docNama, ref, err := h.Store.DecideDoc(r.Context(), caseID, docID, in.Status, in.AdminNote)
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	if in.Status == "lolos" {
		h.Notify.Notify(r.Context(), userID,
			"Dokumen "+docNama+" lolos",
			"Dokumen untuk pengajuan "+ref+" sudah diverifikasi admin.")
	} else {
		h.Notify.Notify(r.Context(), userID,
			"Dokumen "+docNama+" ditolak",
			"Periksa catatan admin lalu unggah ulang: "+in.AdminNote)
	}
	w.WriteHeader(http.StatusNoContent)
}

func (h *Handler) setStage(w http.ResponseWriter, r *http.Request) {
	caseID, ok := httpx.PathID(r, "id")
	if !ok {
		httpx.Error(w, http.StatusBadRequest, "id tidak valid")
		return
	}
	var in StageInput
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.Clean(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	if err := h.Store.SetStage(r.Context(), caseID, in); err != nil {
		httpx.Fail(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

// ownCase fetches a case owned by userID, mapping "missing or not yours" to
// the same ErrNotFound.
func (h *Handler) ownCase(r *http.Request, userID int64) (Case, []Document, error) {
	caseID, ok := httpx.PathID(r, "id")
	if !ok {
		return Case{}, nil, apperr.ErrNotFound
	}
	c, docs, err := h.Store.Get(r.Context(), userID, caseID)
	if errors.Is(err, apperr.ErrNotFound) {
		return Case{}, nil, apperr.ErrNotFound
	}
	return c, docs, err
}

func caseDocIDs(r *http.Request) (caseID, docID int64, ok bool) {
	c, okC := httpx.PathID(r, "id")
	d, okD := httpx.PathID(r, "docId")
	return c, d, okC && okD
}

// uploadError mirrors verification.uploadError for document uploads.
func uploadError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, files.ErrNoFile):
		httpx.Error(w, http.StatusBadRequest, "file wajib diunggah")
	case errors.Is(err, files.ErrTooLarge):
		httpx.Error(w, http.StatusRequestEntityTooLarge, "ukuran file maksimal 5 MB")
	case errors.Is(err, files.ErrBadType):
		httpx.Error(w, http.StatusBadRequest, "file harus JPG, PNG, atau WebP")
	default:
		httpx.Fail(w, err)
	}
}
