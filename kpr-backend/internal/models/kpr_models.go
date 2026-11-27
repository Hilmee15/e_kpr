package models

import "time"

type User struct {
	IDUser       int       `json:"idUser"`
	Nama         string    `json:"nama"`
	Email        string    `json:"email"`
	NoHP         string    `json:"nohp"`
	PasswordHash string    `json:"-"`
	CreatedAt    time.Time `json:"createdAt"`
}

type Admin struct {
	IDAdmin      int    `json:"idAdmin"`
	Nama         string `json:"nama"`
	Email        string `json:"email"`
	NoHP         string `json:"nohp"`
	PasswordHash string `json:"-"`
}

type ProfilKeuangan struct {
	IDUser              int       `json:"idUser"`
	StatusPernikahan    string    `json:"statusPernikahan"`
	Pekerjaan           string    `json:"pekerjaan"`
	PenghasilanBulanan  float64   `json:"penghasilanBulanan"`
	PenghasilanPasangan float64   `json:"penghasilanPasangan"`
	JumlahAnak          int       `json:"jumlahAnak"`
	JumlahAnakSekolah   int       `json:"jumlahAnakSekolah"`
	BiayaPendidikan     float64   `json:"biayaPendidikan"`
	PengeluaranBulanan  float64   `json:"pengeluaranBulanan"`
	CicilanBerjalan     float64   `json:"cicilanBerjalan"`
	TabunganDP          float64   `json:"tabunganDP"`
	TanggalUpdate       time.Time `json:"tanggalUpdate"`
}

type Bank struct {
	IDBank   int         `json:"idBank"`
	NamaBank string      `json:"namaBank"`
	Alamat   string      `json:"alamat"`
	Website  string      `json:"website"`
	Produk   []ProdukKPR `json:"produk,omitempty"`
}

type ProdukKPR struct {
	IDProduk          int     `json:"idProduk"`
	IDBank            int     `json:"idBank"`
	NamaProduk        string  `json:"namaProduk"`
	Deskripsi         string  `json:"deskripsi"`
	SukuBungaFixed    float64 `json:"sukuBungaFixed"`
	MasaFixedTahun    int     `json:"masaFixedTahun"`
	SukuBungaFloating float64 `json:"sukuBungaFloating"`
	TenorMin          int     `json:"tenorMin"`
	TenorMax          int     `json:"tenorMax"`
	DPMinPersen       float64 `json:"dpMinPersen"`
	BiayaProvisi      float64 `json:"biayaProvisi"`
	BiayaAdmin        float64 `json:"biayaAdmin"`
	PenghasilanMin    float64 `json:"penghasilanMin"`
	PlafonMax         float64 `json:"plafonMax"`
}

type BeritaKPR struct {
	IDBerita      int       `json:"idBerita"`
	IDAdmin       int       `json:"idAdmin"`
	Judul         string    `json:"judul"`
	Isi           string    `json:"isi"`
	Sumber        string    `json:"sumber"`
	TanggalTerbit time.Time `json:"tanggalTerbit"`
}

type DetailRekomendasi struct {
	IDDetail        int     `json:"idDetail"`
	IDHasil         int     `json:"idHasil"`
	IDProduk        int     `json:"idProduk"`
	Peringkat       int     `json:"peringkat"`
	CicilanPerBulan float64 `json:"cicilanPerBulan"`
	RasioDSR        float64 `json:"rasioDSR"`
	Skor            float64 `json:"skor"`
	Alasan          string  `json:"alasan"`
}

type HasilRekomendasi struct {
	IDHasil    int                 `json:"idHasil"`
	IDUser     int                 `json:"idUser"`
	HargaRumah float64             `json:"hargaRumah"`
	DPDiajukan float64             `json:"dpDiajukan"`
	Tanggal    time.Time           `json:"tanggal"`
	Detail     []DetailRekomendasi `json:"detail"`
}

// Request DTOs
type RegisterRequest struct {
	Nama     string `json:"nama" binding:"required"`
	Email    string `json:"email" binding:"required,email"`
	NoHP     string `json:"nohp" binding:"required"`
	Password string `json:"password" binding:"required,min=6"`
}

type LoginRequest struct {
	Email    string `json:"email" binding:"required,email"`
	Password string `json:"password" binding:"required"`
}

type KPRCalculationRequest struct {
	HargaRumah float64 `json:"hargaRumah" binding:"required,gt=0"`
	DPDiajukan float64 `json:"dpDiajukan" binding:"required,gte=0"`
	TenorTahun int     `json:"tenorTahun" binding:"required,gt=0"`
}