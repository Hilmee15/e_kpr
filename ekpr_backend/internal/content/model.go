package content

import (
	"fmt"
	"strings"
	"time"
)

type Article struct {
	ID      int64    `json:"id,string"`
	Tanggal string   `json:"tanggal"` // "15 Nov 2026", the label the Flutter app shows
	Judul   string   `json:"judul"`
	Ringkas string   `json:"ringkas"`
	Isi     []string `json:"isi"` // list of paragraphs
}

type Term struct {
	ID      int64  `json:"id,string"`
	Istilah string `json:"istilah"`
	Arti    string `json:"arti"`
}

// ---- request bodies ----

type ArticleInput struct {
	Judul   string   `json:"judul"`
	Ringkas string   `json:"ringkas"`
	Isi     []string `json:"isi"`
}

func (in *ArticleInput) Clean() string {
	in.Judul = strings.TrimSpace(in.Judul)
	in.Ringkas = strings.TrimSpace(in.Ringkas)
	var paras []string
	for _, p := range in.Isi {
		if p = strings.TrimSpace(p); p != "" {
			paras = append(paras, p)
		}
	}
	in.Isi = paras
	switch {
	case in.Judul == "":
		return "judul wajib diisi"
	case in.Ringkas == "":
		return "ringkas wajib diisi"
	case len(in.Isi) == 0:
		return "isi minimal satu paragraf"
	}
	return ""
}

type TermInput struct {
	Istilah string `json:"istilah"`
	Arti    string `json:"arti"`
}

func (in *TermInput) Clean() string {
	in.Istilah = strings.TrimSpace(in.Istilah)
	in.Arti = strings.TrimSpace(in.Arti)
	if in.Istilah == "" || in.Arti == "" {
		return "istilah dan arti wajib diisi"
	}
	return ""
}

// ---- date label ----

var bulan = [...]string{"Jan", "Feb", "Mar", "Apr", "Mei", "Jun", "Jul", "Agu", "Sep", "Okt", "Nov", "Des"}
var wib = time.FixedZone("WIB", 7*60*60)

// Tanggal formats a timestamp as e.g. "15 Nov 2026" in WIB, whatever the server's timezone is.
func Tanggal(t time.Time) string {
	t = t.In(wib)
	return fmt.Sprintf("%d %s %d", t.Day(), bulan[t.Month()-1], t.Year())
}
