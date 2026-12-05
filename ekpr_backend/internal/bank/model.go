package bank

import (
	"math"
	"strings"
)

type Product struct {
	ID       int64   `json:"id,string"`
	Nama     string  `json:"nama"`
	Bunga    float64 `json:"bunga"`
	TenorMax int     `json:"tenorMax"`
}

type Bank struct {
	ID     int64     `json:"id,string"`
	Nama   string    `json:"nama"`
	Alamat string    `json:"alamat"`
	Produk []Product `json:"produk"`
}

// ---- request bodies ----

type BankInput struct {
	Nama   string `json:"nama"`
	Alamat string `json:"alamat"`
}

// Clean trims the fields and returns an error message, or "" if valid.
func (in *BankInput) Clean() string {
	in.Nama = strings.TrimSpace(in.Nama)
	in.Alamat = strings.TrimSpace(in.Alamat)
	if in.Nama == "" {
		return "nama wajib diisi"
	}
	return ""
}

type ProductInput struct {
	Nama     string  `json:"nama"`
	Bunga    float64 `json:"bunga"`
	TenorMax int     `json:"tenorMax"`
}

func (in *ProductInput) Clean() string {
	in.Nama = strings.TrimSpace(in.Nama)
	in.Bunga = math.Round(in.Bunga*100) / 100
	switch {
	case in.Nama == "":
		return "nama produk wajib diisi"
	case in.Bunga <= 0 || in.Bunga > 50:
		return "bunga harus antara 0 dan 50 (persen per tahun)"
	case in.TenorMax < 1 || in.TenorMax > 30:
		return "tenorMax harus 1 sampai 30 tahun"
	}
	return ""
}
