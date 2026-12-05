package calc

import "math"

const (
	RasioAman     = 0.30 // installment <= 30% of income -> layak
	RasioMaks     = 0.35 // up to 35% -> borderline
	RasioTargetDP = 0.32 // DP suggestion aims for ~32%, same as the Flutter app

	BPHTBRate      = 0.05
	NPOPTKPDefault = 80_000_000 // tax-free threshold, differs per region (see section 7)
	NotarisRate    = 0.01
	PNBPRate       = 0.001
	PNBPFlat       = 50_000
)

// Annuity returns the monthly installment (rounded to whole rupiah).
func Annuity(pokok int64, bungaPct float64, tahun int) int64 {
	n := float64(tahun * 12)
	if n <= 0 {
		return 0
	}
	i := bungaPct / 100 / 12
	if i == 0 {
		return int64(math.Round(float64(pokok) / n))
	}
	return int64(math.Round(float64(pokok) * i / (1 - math.Pow(1+i, -n))))
}

func Pokok(harga int64, dpPersen int) int64 {
	return harga - harga*int64(dpPersen)/100
}

type Costs struct {
	BPHTB   int64 `json:"bphtb"`
	Notaris int64 `json:"notaris"`
	PNBP    int64 `json:"pnbpBalikNama"`
	Total   int64 `json:"total"`
}

func EstimateCosts(harga, npoptkp int64) Costs {
	kena := harga - npoptkp
	if kena < 0 {
		kena = 0
	}
	c := Costs{
		BPHTB:   int64(math.Round(float64(kena) * BPHTBRate)),
		Notaris: int64(math.Round(float64(harga) * NotarisRate)),
		PNBP:    int64(math.Round(float64(harga)*PNBPRate)) + PNBPFlat,
	}
	c.Total = c.BPHTB + c.Notaris + c.PNBP
	return c
}

const (
	Layak             = "layak"
	PerluDPLebihBesar = "perlu_dp_lebih_besar"
	BelumLayak        = "belum_layak"
)

type Eligibility struct {
	Angsuran     int64   `json:"angsuran"`
	Rasio        float64 `json:"rasio"` // 0.28 = 28%
	Sisa         int64   `json:"sisaPenghasilan"`
	Putusan      string  `json:"putusan"`
	DPAmanPersen *int    `json:"dpAmanPersen,omitempty"`
}

func CheckEligibility(penghasilan, pengeluaran, harga int64, dpPersen int, bungaPct float64, tahun int) Eligibility {
	ang := Annuity(Pokok(harga, dpPersen), bungaPct, tahun)
	e := Eligibility{
		Angsuran: ang,
		Rasio:    float64(ang) / float64(penghasilan), // caller guarantees penghasilan > 0
		Sisa:     penghasilan - pengeluaran - ang,
	}
	switch {
	case e.Rasio <= RasioAman:
		e.Putusan = Layak
	case e.Rasio <= RasioMaks:
		e.Putusan = PerluDPLebihBesar
	default:
		e.Putusan = BelumLayak
	}
	if e.Putusan != Layak {
		dp := dpAgarAman(penghasilan, harga, bungaPct, tahun)
		e.DPAmanPersen = &dp
	}
	return e
}

func dpAgarAman(penghasilan, harga int64, bungaPct float64, tahun int) int {
	i := bungaPct / 100 / 12
	n := float64(tahun * 12)
	pokokMaks := RasioTargetDP * float64(penghasilan) * (1 - math.Pow(1+i, -n)) / i
	dp := int(math.Ceil((1 - pokokMaks/float64(harga)) * 100))
	if dp < 0 {
		return 0
	}
	if dp > 100 {
		return 100
	}
	return dp
}
