package adminuser

import (
	"regexp"
	"strings"
	"time"
)

const (
	Active    = "active"
	Suspended = "suspended"
	Banned    = "banned"
)

var emailRe = regexp.MustCompile(`^[^@\s]+@[^@\s]+\.[^@\s]+$`)

type User struct {
	ID             int64      `json:"id,string"`
	Nama           string     `json:"nama"`
	Email          string     `json:"email"`
	Hp             string     `json:"hp"`
	Status         string     `json:"status"`
	StatusReason   string     `json:"statusReason"`
	SuspendedUntil *time.Time `json:"suspendedUntil"`
}

type StatusInput struct {
	Status string     `json:"status"`
	Reason string     `json:"reason"`
	Until  *time.Time `json:"until"` // e.g. "2026-12-31T00:00:00Z"
}

// EditInput changes a customer's identity fields.
type EditInput struct {
	Nama  string `json:"nama"`
	Email string `json:"email"`
	Hp    string `json:"hp"`
}

// Clean trims and checks the identity fields, matching the register rules.
func (in *EditInput) Clean() string {
	in.Nama = strings.TrimSpace(in.Nama)
	in.Email = strings.ToLower(strings.TrimSpace(in.Email))
	in.Hp = strings.TrimSpace(in.Hp)
	switch {
	case len(in.Nama) < 3 || len(in.Nama) > 100:
		return "nama minimal 3 dan maksimal 100 karakter"
	case !emailRe.MatchString(in.Email) || len(in.Email) > 100:
		return "format email tidak valid"
	case len(in.Hp) > 20:
		return "nomor HP maksimal 20 karakter"
	}
	return ""
}

// Clean enforces the rules; now is passed in so the rule is easy to test.
func (in *StatusInput) Clean(now time.Time) string {
	in.Status = strings.ToLower(strings.TrimSpace(in.Status))
	in.Reason = strings.TrimSpace(in.Reason)
	if len(in.Reason) > 300 {
		return "alasan maksimal 300 karakter"
	}
	switch in.Status {
	case Active:
		in.Reason, in.Until = "", nil // reactivating clears everything
	case Banned:
		if in.Reason == "" {
			return "alasan wajib diisi"
		}
		in.Until = nil // a ban has no end date
	case Suspended:
		if in.Reason == "" {
			return "alasan wajib diisi"
		}
		if in.Until == nil || !in.Until.After(now) {
			return "until wajib diisi dan harus di masa depan (contoh 2026-12-31T00:00:00Z)"
		}
	default:
		return "status harus active, suspended, atau banned"
	}
	return ""
}
