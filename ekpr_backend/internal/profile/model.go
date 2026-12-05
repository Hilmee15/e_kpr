package profile

import (
	"regexp"
	"strings"
)

const maxUang = 10_000_000_000

type Profile struct {
	ID          int64  `json:"id,string"`
	Nama        string `json:"nama"`
	Email       string `json:"email"`
	Hp          string `json:"hp"`
	Alamat      string `json:"alamat"`
	Pekerjaan   string `json:"pekerjaan"`
	Penghasilan int64  `json:"penghasilan"`
	Pengeluaran int64  `json:"pengeluaran"`
	Role        string `json:"role"` // "user" | "admin", so the app can route after a session restore
}

// Income is what the eligibility check needs.
type Income struct{ Penghasilan, Pengeluaran int64 }

type UpdateInput struct {
	Nama        string `json:"nama"`
	Email       string `json:"email"`
	Hp          string `json:"hp"`
	Alamat      string `json:"alamat"`
	Pekerjaan   string `json:"pekerjaan"`
	Penghasilan int64  `json:"penghasilan"`
	Pengeluaran int64  `json:"pengeluaran"`
}

var emailRe = regexp.MustCompile(`^[^@\s]+@[^@\s]+\.[^@\s]+$`)

func digits(s string) string {
	return strings.Map(func(r rune) rune {
		if r >= '0' && r <= '9' {
			return r
		}
		return -1
	}, s)
}

func (in *UpdateInput) Clean() string {
	in.Nama = strings.TrimSpace(in.Nama)
	in.Email = strings.TrimSpace(in.Email)
	in.Hp = strings.TrimSpace(in.Hp)
	in.Alamat = strings.TrimSpace(in.Alamat)
	in.Pekerjaan = strings.TrimSpace(in.Pekerjaan)
	d := len(digits(in.Hp))

	switch {
	case in.Nama == "" || len(in.Nama) > 100:
		return "nama wajib diisi (maksimal 100 karakter)"
	case len(in.Email) > 254 || !emailRe.MatchString(in.Email):
		return "format email belum benar"
	case d < 9 || d > 15:
		return "nomor HP harus 9 sampai 15 digit"
	case len(in.Alamat) > 300:
		return "alamat maksimal 300 karakter"
	case len(in.Pekerjaan) > 100:
		return "pekerjaan maksimal 100 karakter"
	case in.Penghasilan < 0 || in.Penghasilan > maxUang:
		return "penghasilan tidak valid"
	case in.Pengeluaran < 0 || in.Pengeluaran > maxUang:
		return "pengeluaran tidak valid"
	}
	return ""
}
