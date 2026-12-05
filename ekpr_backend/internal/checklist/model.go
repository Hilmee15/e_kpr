package checklist

import "strings"

var Jenis = []string{"secondary", "baru", "takeover"}

func ValidJenis(j string) bool {
	for _, v := range Jenis {
		if v == j {
			return true
		}
	}
	return false
}

type ReplaceInput struct {
	Dokumen []string `json:"dokumen"`
}

func (in *ReplaceInput) Clean() string {
	var out []string
	seen := map[string]bool{}
	for _, d := range in.Dokumen {
		d = strings.TrimSpace(d)
		if d == "" || seen[strings.ToLower(d)] {
			continue
		}
		if len(d) > 100 {
			return "nama dokumen maksimal 100 karakter"
		}
		seen[strings.ToLower(d)] = true
		out = append(out, d)
	}
	switch {
	case len(out) == 0:
		return "daftar dokumen tidak boleh kosong"
	case len(out) > 50:
		return "maksimal 50 dokumen"
	}
	in.Dokumen = out
	return ""
}
