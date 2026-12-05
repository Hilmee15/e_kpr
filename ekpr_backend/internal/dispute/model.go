package dispute

import (
	"strings"
	"time"
)

const (
	Open     = "open"
	InReview = "in_review"
	Resolved = "resolved"
	Rejected = "rejected"
)

func ValidStatus(s string) bool {
	return s == Open || s == InReview || s == Resolved || s == Rejected
}

type Dispute struct {
	ID        int64     `json:"id,string"`
	UserID    int64     `json:"userId,string"`
	UserNama  string    `json:"userNama"`
	CaseRef   string    `json:"caseRef"`
	Subjek    string    `json:"subjek"`
	Isi       string    `json:"isi"`
	Status    string    `json:"status"`
	AdminNote string    `json:"adminNote"`
	CreatedAt time.Time `json:"createdAt"`
	UpdatedAt time.Time `json:"updatedAt"`
}

type CreateInput struct {
	CaseRef string `json:"caseRef"` // optional, e.g. KPR-2612-0001
	Subjek  string `json:"subjek"`
	Isi     string `json:"isi"`
}

func (in *CreateInput) Clean() string {
	in.CaseRef = strings.TrimSpace(in.CaseRef)
	in.Subjek = strings.TrimSpace(in.Subjek)
	in.Isi = strings.TrimSpace(in.Isi)
	switch {
	case in.Subjek == "" || len(in.Subjek) > 150:
		return "subjek wajib diisi (maksimal 150 karakter)"
	case in.Isi == "" || len(in.Isi) > 2000:
		return "isi komplain wajib diisi (maksimal 2000 karakter)"
	case len(in.CaseRef) > 30:
		return "nomor pengajuan maksimal 30 karakter"
	}
	return ""
}

type HandleInput struct {
	Status    string `json:"status"`
	AdminNote string `json:"adminNote"`
}

func (in *HandleInput) Clean() string {
	in.Status = strings.TrimSpace(in.Status)
	in.AdminNote = strings.TrimSpace(in.AdminNote)
	switch {
	case !ValidStatus(in.Status):
		return "status harus open, in_review, resolved, atau rejected"
	case (in.Status == Resolved || in.Status == Rejected) && in.AdminNote == "":
		return "adminNote wajib diisi saat komplain ditutup"
	case len(in.AdminNote) > 1000:
		return "adminNote maksimal 1000 karakter"
	}
	return ""
}
