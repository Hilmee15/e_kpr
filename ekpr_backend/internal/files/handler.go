package files

import (
	"database/sql"
	"net/http"
	"path/filepath"

	"ekpr-backend/internal/httpx"
)

type Handler struct {
	DB  *sql.DB
	Dir string
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.Handle("GET /api/files/{name}", httpx.RequireLogin(http.HandlerFunc(h.serve)))
}

// serve streams a stored file to its owner or an admin; unknown and
// unauthorized names answer the same 404 so probing learns nothing.
func (h *Handler) serve(w http.ResponseWriter, r *http.Request) {
	name := r.PathValue("name")
	if !allowedName.MatchString(name) {
		httpx.Error(w, http.StatusNotFound, "file tidak ditemukan")
		return
	}
	claims, _ := httpx.ClaimsFrom(r.Context())
	if claims.Role != "admin" {
		var owner int64
		err := h.DB.QueryRowContext(r.Context(), `
			SELECT user_id FROM verifications WHERE ktp_path = $1 OR selfie_path = $2
			UNION
			SELECT c.user_id FROM case_documents cd JOIN cases c ON c.id = cd.case_id
			WHERE cd.file_path = $1 OR cd.file_path = $2`, name, name).Scan(&owner)
		if err != nil || owner != claims.UserID {
			httpx.Error(w, http.StatusNotFound, "file tidak ditemukan")
			return
		}
	}
	// allowedName already excludes path separators.
	http.ServeFile(w, r, filepath.Join(h.Dir, name))
}
