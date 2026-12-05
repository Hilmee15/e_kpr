package auth

import (
	"regexp"
	"strings"
)

// User is what the API is allowed to say about an account. password_hash
// never leaves the store.
type User struct {
	ID    int64  `json:"id,string"`
	Nama  string `json:"nama"`
	Email string `json:"email"`
	HP    string `json:"hp"`
	Role  string `json:"role"`
}

type RegisterInput struct {
	Nama     string `json:"nama"`
	Email    string `json:"email"`
	Password string `json:"password"`
	Hp       string `json:"hp"` // optional, stored on the profile
}

var emailRe = regexp.MustCompile(`^[^@\s]+@[^@\s]+\.[^@\s]+$`)

func (in *RegisterInput) Clean() string {
	in.Nama = strings.TrimSpace(in.Nama)
	in.Email = strings.ToLower(strings.TrimSpace(in.Email))
	in.Hp = strings.TrimSpace(in.Hp)
	switch {
	case in.Nama == "" || len(in.Nama) > 100:
		return "nama wajib diisi, maksimal 100 karakter"
	case !emailRe.MatchString(in.Email) || len(in.Email) > 100:
		return "format email tidak valid"
	case len(in.Password) < 8:
		return "password minimal 8 karakter"
	case len(in.Hp) > 20:
		return "nomor HP maksimal 20 karakter"
	}
	return ""
}

type LoginInput struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

func (in *LoginInput) Clean() string {
	in.Email = strings.ToLower(strings.TrimSpace(in.Email))
	switch {
	case !emailRe.MatchString(in.Email):
		return "format email tidak valid"
	case in.Password == "":
		return "password wajib diisi"
	}
	return ""
}

type ForgotInput struct {
	Email string `json:"email"`
}

func (in *ForgotInput) Clean() string {
	in.Email = strings.ToLower(strings.TrimSpace(in.Email))
	if !emailRe.MatchString(in.Email) {
		return "format email tidak valid"
	}
	return ""
}

type ResetInput struct {
	Token    string `json:"token"`
	Password string `json:"password"`
}

func (in *ResetInput) Clean() string {
	in.Token = strings.TrimSpace(in.Token)
	switch {
	case in.Token == "":
		return "token reset wajib diisi"
	case len(in.Password) < 8:
		return "password minimal 8 karakter"
	}
	return ""
}
