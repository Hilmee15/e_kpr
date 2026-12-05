package auth

import "testing"

func TestRegisterClean(t *testing.T) {
	cases := []struct {
		name    string
		in      RegisterInput
		wantErr string
	}{
		{"ok", RegisterInput{Nama: " Budi ", Email: " Budi@Test.id ", Password: "rahasia123"}, ""},
		{"nama kosong", RegisterInput{Email: "b@test.id", Password: "rahasia123"}, "nama wajib diisi, maksimal 100 karakter"},
		{"email tanpa @", RegisterInput{Nama: "B", Email: "btest.id", Password: "rahasia123"}, "format email tidak valid"},
		{"password pendek", RegisterInput{Nama: "B", Email: "b@test.id", Password: "pendek"}, "password minimal 8 karakter"},
	}
	for _, c := range cases {
		t.Run(c.name, func(t *testing.T) {
			if got := c.in.Clean(); got != c.wantErr {
				t.Fatalf("Clean() = %q, want %q", got, c.wantErr)
			}
			if c.name == "ok" && c.in.Email != "budi@test.id" {
				t.Fatalf("email tidak dinormalisasi: %q", c.in.Email)
			}
		})
	}
}

func TestResetClean(t *testing.T) {
	in := ResetInput{Token: " ", Password: "pendek"}
	if got := in.Clean(); got != "token reset wajib diisi" {
		t.Fatalf("Clean() = %q", got)
	}
	in = ResetInput{Token: "abc", Password: "pendek"}
	if got := in.Clean(); got != "password minimal 8 karakter" {
		t.Fatalf("Clean() = %q", got)
	}
}
