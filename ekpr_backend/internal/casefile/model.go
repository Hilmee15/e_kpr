package casefile

import (
	"fmt"
	"strings"
)

// Case is one KPR application. Ref is derived from id + month, matching the
// "KPR-YYMM-NNNN" format the app already shows.
type Case struct {
	ID        int64      `json:"id,string"`
	Ref       string     `json:"ref"`
	Jenis     string     `json:"jenis"`
	Rumah     string     `json:"rumah"`
	Harga     int64      `json:"harga"`
	Stage     int        `json:"stage"`
	Selesai   bool       `json:"selesai"`
	CreatedAt string     `json:"createdAt"`
	Dokumen   []Document `json:"dokumen"`
}

type Document struct {
	ID        int64  `json:"id,string"`
	Urutan    int    `json:"urutan"`
	Nama      string `json:"nama"`
	Status    string `json:"status"`
	AdminNote string `json:"adminNote"`
	FileURL   string `json:"fileUrl"`
}

// AdminRow is the admin list view of a case, joined with the owner.
type AdminRow struct {
	Case
	UserNama  string `json:"userNama"`
	UserEmail string `json:"userEmail"`
}

func buildRef(id int64, created string) string {
	// created is "2006-01-02..." from the DB; YYMM is all the ref needs.
	yy, mm := created[2:4], created[5:7]
	return fmt.Sprintf("KPR-%s%s-%04d", yy, mm, id)
}

type CreateInput struct {
	Jenis string `json:"jenis"`
	Rumah string `json:"rumah"`
	Harga int64  `json:"harga"`
}

func (in *CreateInput) Clean() string {
	in.Jenis = strings.TrimSpace(in.Jenis)
	in.Rumah = strings.TrimSpace(in.Rumah)
	switch {
	case in.Jenis != "secondary" && in.Jenis != "baru" && in.Jenis != "takeover":
		return "jenis harus secondary, baru, atau takeover"
	case in.Rumah == "" || len(in.Rumah) > 150:
		return "rumah wajib diisi, maksimal 150 karakter"
	case in.Harga < 0 || in.Harga > 10_000_000_000:
		return "harga harus antara 0 dan 10 miliar"
	}
	return ""
}

type StageInput struct {
	Stage   int  `json:"stage"`
	Selesai bool `json:"selesai"`
}

func (in *StageInput) Clean() string {
	if in.Stage < 1 || in.Stage > 7 {
		return "stage harus 1 sampai 7"
	}
	return ""
}

type DocumentDecisionInput struct {
	Status    string `json:"status"`
	AdminNote string `json:"adminNote"`
}

func (in *DocumentDecisionInput) Clean() string {
	in.Status = strings.TrimSpace(in.Status)
	in.AdminNote = strings.TrimSpace(in.AdminNote)
	switch {
	case in.Status != "lolos" && in.Status != "ditolak":
		return "status harus lolos atau ditolak"
	case in.Status == "ditolak" && in.AdminNote == "":
		return "adminNote wajib saat menolak"
	}
	return ""
}
