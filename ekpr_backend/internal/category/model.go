package category

import (
	"regexp"
	"strings"
)

type Category struct {
	ID    int64  `json:"id,string"`
	Kode  string `json:"kode"`
	Nama  string `json:"nama"`
	Aktif bool   `json:"aktif"`
}

var kodeRe = regexp.MustCompile(`^[a-z0-9_]{2,30}$`)

type Input struct {
	Kode  string `json:"kode"`
	Nama  string `json:"nama"`
	Aktif *bool  `json:"aktif"` // omitted means true
}

func (in *Input) Clean() string {
	in.Kode = strings.TrimSpace(strings.ToLower(in.Kode))
	in.Nama = strings.TrimSpace(in.Nama)
	if in.Aktif == nil {
		t := true
		in.Aktif = &t
	}
	switch {
	case !kodeRe.MatchString(in.Kode):
		return "kode harus 2-30 karakter: huruf kecil, angka, atau _"
	case in.Nama == "":
		return "nama wajib diisi"
	}
	return ""
}
