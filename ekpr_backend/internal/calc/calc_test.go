package calc

import "testing"

func near(a, b, tol int64) bool {
	d := a - b
	if d < 0 {
		d = -d
	}
	return d <= tol
}

func TestPokok(t *testing.T) {
	if got := Pokok(750_000_000, 20); got != 600_000_000 {
		t.Errorf("Pokok = %d, want 600000000", got)
	}
}

func TestAnnuity(t *testing.T) {
	tests := []struct {
		name  string
		pokok int64
		bunga float64
		tahun int
		want  int64
		tol   int64
	}{
		{"zero rate", 120_000_000, 0, 10, 1_000_000, 0},
		{"12 percent one year", 100_000_000, 12, 1, 8_884_879, 2},
		{"zero years", 100_000_000, 8.5, 0, 0, 0},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got := Annuity(tc.pokok, tc.bunga, tc.tahun)
			if !near(got, tc.want, tc.tol) {
				t.Errorf("Annuity = %d, want %d (tolerance %d)", got, tc.want, tc.tol)
			}
		})
	}
}

func TestEstimateCosts(t *testing.T) {
	c := EstimateCosts(750_000_000, NPOPTKPDefault)
	want := Costs{BPHTB: 33_500_000, Notaris: 7_500_000, PNBP: 800_000, Total: 41_800_000}
	if c != want {
		t.Errorf("got %+v, want %+v", c, want)
	}

	// Price below the tax-free threshold: BPHTB must be 0, never negative.
	low := EstimateCosts(50_000_000, NPOPTKPDefault)
	if low.BPHTB != 0 {
		t.Errorf("BPHTB below threshold = %d, want 0", low.BPHTB)
	}
}

func TestCheckEligibility(t *testing.T) {
	// Price 750 jt, DP 20%, 15 years, 8.5% -> installment is about 5.9 jt
	tests := []struct {
		name        string
		penghasilan int64
		want        string
		wantDP      bool // should a DP suggestion be present?
	}{
		{"income 30 jt", 30_000_000, Layak, false},
		{"income 20 jt", 20_000_000, Layak, false},            // about 29.5%
		{"income 18 jt", 18_000_000, PerluDPLebihBesar, true}, // about 32.8%
		{"income 15 jt", 15_000_000, BelumLayak, true},        // about 39.4%
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			e := CheckEligibility(tc.penghasilan, 0, 750_000_000, 20, 8.5, 15)
			if e.Putusan != tc.want {
				t.Errorf("putusan = %s (rasio %.3f), want %s", e.Putusan, e.Rasio, tc.want)
			}
			if (e.DPAmanPersen != nil) != tc.wantDP {
				t.Errorf("DPAmanPersen presence = %v, want %v", e.DPAmanPersen != nil, tc.wantDP)
			}
		})
	}
}

// The suggested DP must actually bring the ratio down to about the 32% target.
func TestDPAmanWorks(t *testing.T) {
	e := CheckEligibility(15_000_000, 0, 750_000_000, 20, 8.5, 15)
	if e.DPAmanPersen == nil {
		t.Fatal("expected a DP suggestion")
	}
	after := CheckEligibility(15_000_000, 0, 750_000_000, *e.DPAmanPersen, 8.5, 15)
	if after.Rasio > 0.33 {
		t.Errorf("ratio after suggested DP = %.3f, want <= 0.33", after.Rasio)
	}
}
