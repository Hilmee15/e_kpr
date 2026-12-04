package verification

import (
	"strings"
)

type Verification struct {
	ID        int64  `json:"id,string"`
	Status    string `json:"status"`
	AdminNote string `json:"adminNote"`
	KTPURL    string `json:"ktpUrl"`
	SelfieURL string `json:"selfieUrl"`
}

type AdminRow struct {
	Verification
	UserNama  string `json:"userNama"`
	UserEmail string `json:"userEmail"`
}

type DecisionInput struct {
	Status    string `json:"status"`
	AdminNote string `json:"adminNote"`
}

// Clean validates the admin decision: lolos or ditolak, and a note is
// required when rejecting so the user always knows why.
func (in *DecisionInput) Clean() string {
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
