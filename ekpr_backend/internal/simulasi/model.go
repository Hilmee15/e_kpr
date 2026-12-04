package simulasi

import "ekpr-backend/internal/calc"

// Same assumed rate the Flutter eligibility screen uses.
const bungaDefault = 8.5

// ---- shared loan fields ----

type Loan struct {
	Harga    int64 `json:"harga"`
	DPPersen int   `json:"dpPersen"`
	Tenor    int   `json:"tenor"` // years
}

func (l Loan) validate() string {
	switch {
	case l.Harga < 10_000_000 || l.Harga > 100_000_000_000:
		return "harga harus antara Rp 10 juta dan Rp 100 miliar"
	case l.DPPersen < 0 || l.DPPersen > 90:
		return "dpPersen harus 0 sampai 90"
	case l.Tenor < 1 || l.Tenor > 30:
		return "tenor harus 1 sampai 30 tahun"
	}
	return ""
}

// ---- simulate ----

type SimulateRequest struct {
	Loan
	Bunga float64 `json:"bunga"` // percent per year
}

func (r SimulateRequest) validate() string {
	if msg := r.Loan.validate(); msg != "" {
		return msg
	}
	if r.Bunga <= 0 || r.Bunga > 50 {
		return "bunga harus antara 0 dan 50 (persen per tahun)"
	}
	return ""
}

type SimulateResponse struct {
	Harga      int64   `json:"harga"`
	DPPersen   int     `json:"dpPersen"`
	DP         int64   `json:"dp"`
	Pokok      int64   `json:"pokok"`
	Tenor      int     `json:"tenor"`
	Bunga      float64 `json:"bunga"`
	Angsuran   int64   `json:"angsuranBulanan"`
	TotalBayar int64   `json:"totalBayar"`
	TotalBunga int64   `json:"totalBunga"`
}

// ---- compare ----

type Option struct {
	BankID   int64   `json:"bankId,string"`
	Bank     string  `json:"bank"`
	ProdukID int64   `json:"produkId,string"`
	Produk   string  `json:"produk"`
	Bunga    float64 `json:"bunga"`
	Tenor    int     `json:"tenor"` // capped at the product's tenorMax
	Angsuran int64   `json:"angsuran"`
}

// ---- costs ----

type CostsRequest struct {
	Harga   int64  `json:"harga"`
	NPOPTKP *int64 `json:"npoptkp"` // optional; default calc.NPOPTKPDefault
}

func (r CostsRequest) validate() string {
	if r.Harga < 10_000_000 || r.Harga > 100_000_000_000 {
		return "harga harus antara Rp 10 juta dan Rp 100 miliar"
	}
	if r.NPOPTKP != nil && *r.NPOPTKP < 0 {
		return "npoptkp tidak boleh negatif"
	}
	return ""
}

type CostsResponse struct {
	Harga   int64 `json:"harga"`
	NPOPTKP int64 `json:"npoptkp"`
	calc.Costs
	Catatan string `json:"catatan"`
}

const costsNote = "Perkiraan. BPHTB memakai harga transaksi sebagai dasar (NPOP), " +
	"dan NPOPTKP berbeda per daerah."

// ---- eligibility ----

type EligibilityRequest struct {
	Loan
	Bunga       float64 `json:"bunga"` // optional; default bungaDefault
	Penghasilan int64   `json:"penghasilan"`
	Pengeluaran int64   `json:"pengeluaran"`
}

func (r EligibilityRequest) validate() string {
	if msg := r.Loan.validate(); msg != "" {
		return msg
	}
	switch {
	case r.Penghasilan < 0:
		return "penghasilan tidak boleh negatif"
	case r.Pengeluaran < 0:
		return "pengeluaran tidak boleh negatif"
	case r.Bunga < 0 || r.Bunga > 50:
		return "bunga harus antara 0 dan 50 (persen per tahun)"
	}
	return ""
}
