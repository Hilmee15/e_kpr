package simulasi

import (
	"net/http"
	"sort"

	"ekpr-backend/internal/bank"
	"ekpr-backend/internal/calc"
	"ekpr-backend/internal/httpx"
	"ekpr-backend/internal/profile"
)

type Handler struct {
	Banks    *bank.Store
	Profiles *profile.Store
}

func (h *Handler) Register(mux *http.ServeMux) {
	mux.HandleFunc("POST /api/calc/simulate", h.simulate)
	mux.HandleFunc("POST /api/calc/compare", h.compare)
	mux.HandleFunc("POST /api/calc/costs", h.costs)
	mux.Handle("POST /api/calc/eligibility", httpx.RequireLogin(http.HandlerFunc(h.eligibility)))
}

func (h *Handler) simulate(w http.ResponseWriter, r *http.Request) {
	var in SimulateRequest
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.validate(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	pokok := calc.Pokok(in.Harga, in.DPPersen)
	ang := calc.Annuity(pokok, in.Bunga, in.Tenor)
	total := ang * int64(in.Tenor) * 12
	httpx.JSON(w, http.StatusOK, SimulateResponse{
		Harga:      in.Harga,
		DPPersen:   in.DPPersen,
		DP:         in.Harga - pokok,
		Pokok:      pokok,
		Tenor:      in.Tenor,
		Bunga:      in.Bunga,
		Angsuran:   ang,
		TotalBayar: total,
		TotalBunga: total - pokok,
	})
}

// compare lists every bank product with its monthly installment, cheapest first.
func (h *Handler) compare(w http.ResponseWriter, r *http.Request) {
	var in Loan
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.validate(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	banks, err := h.Banks.List(r.Context())
	if err != nil {
		httpx.Fail(w, err)
		return
	}
	pokok := calc.Pokok(in.Harga, in.DPPersen)
	opts := []Option{}
	for _, b := range banks {
		for _, p := range b.Produk {
			tenor := in.Tenor
			if p.TenorMax < tenor {
				tenor = p.TenorMax // same rule as the Flutter app
			}
			opts = append(opts, Option{
				BankID: b.ID, Bank: b.Nama,
				ProdukID: p.ID, Produk: p.Nama,
				Bunga: p.Bunga, Tenor: tenor,
				Angsuran: calc.Annuity(pokok, p.Bunga, tenor),
			})
		}
	}
	sort.Slice(opts, func(i, j int) bool { return opts[i].Angsuran < opts[j].Angsuran })
	httpx.JSON(w, http.StatusOK, map[string]any{"pokok": pokok, "hasil": opts})
}

func (h *Handler) costs(w http.ResponseWriter, r *http.Request) {
	var in CostsRequest
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.validate(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}
	npoptkp := int64(calc.NPOPTKPDefault)
	if in.NPOPTKP != nil {
		npoptkp = *in.NPOPTKP
	}
	httpx.JSON(w, http.StatusOK, CostsResponse{
		Harga:   in.Harga,
		NPOPTKP: npoptkp,
		Costs:   calc.EstimateCosts(in.Harga, npoptkp),
		Catatan: costsNote,
	})
}

func (h *Handler) eligibility(w http.ResponseWriter, r *http.Request) {
	var in EligibilityRequest
	if !httpx.Decode(w, r, &in) {
		return
	}
	if msg := in.validate(); msg != "" {
		httpx.Error(w, http.StatusBadRequest, msg)
		return
	}

	// Income not sent -> use what the user saved in their profile.
	if in.Penghasilan == 0 {
		claims, _ := httpx.ClaimsFrom(r.Context())
		inc, err := h.Profiles.Income(r.Context(), claims.UserID)
		if err != nil {
			httpx.Fail(w, err)
			return
		}
		in.Penghasilan = inc.Penghasilan
		if in.Pengeluaran == 0 {
			in.Pengeluaran = inc.Pengeluaran
		}
	}
	if in.Penghasilan <= 0 {
		httpx.Error(w, http.StatusBadRequest, "penghasilan wajib diisi (kirim di permintaan atau simpan di profil)")
		return
	}
	if in.Bunga == 0 {
		in.Bunga = bungaDefault
	}

	e := calc.CheckEligibility(in.Penghasilan, in.Pengeluaran, in.Harga, in.DPPersen, in.Bunga, in.Tenor)
	httpx.JSON(w, http.StatusOK, struct {
		calc.Eligibility
		AsumsiBunga float64 `json:"asumsiBunga"`
	}{e, in.Bunga})
}
