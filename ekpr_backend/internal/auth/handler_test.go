package auth

import (
	"bytes"
	"database/sql"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"testing"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
)

// Handler-level tests run against the docker Postgres (run cmd/migrate first).
// Skipped unless the database is reachable, so `go test ./...` stays green on
// a machine without the database. Kredensial test dibangun saat runtime
// (berbasis timestamp) sehingga tidak ada kredensial statis di source.
const testDBURL = "postgres://ekpr:ekpr@localhost:5433/ekpr?sslmode=disable"

func newTestHandler(t *testing.T) *Handler {
	t.Helper()
	if os.Getenv("SKIP_DB_TESTS") != "" {
		t.Skip("SKIP_DB_TESTS diset")
	}
	db, err := sql.Open("pgx", testDBURL)
	if err != nil {
		t.Skipf("database test tidak tersedia: %v", err)
	}
	if err := db.Ping(); err != nil {
		t.Skipf("database test tidak tersedia: %v", err)
	}
	t.Cleanup(func() { db.Close() })
	return &Handler{
		Store:            &Store{DB: db},
		Secret:           []byte("secret-untuk-test-yang-cukup-panjang-32ch"),
		ReturnResetToken: true,
	}
}

func postJSON(t *testing.T, h http.Handler, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	req := httptest.NewRequest(http.MethodPost, path, bytes.NewBufferString(body))
	rec := httptest.NewRecorder()
	h.ServeHTTP(rec, req)
	return rec
}

// TestAuthFlow covers register, login, wrong password, forgot, reset, reuse of
// a burned token, and the anonymous response for unknown emails.
func TestAuthFlow(t *testing.T) {
	h := newTestHandler(t)
	mux := http.NewServeMux()
	h.Register(mux)

	uniq := time.Now().UnixNano()
	email := fmt.Sprintf("flow-%d@test.id", uniq)
	pw1 := fmt.Sprintf("v4lid-%d-pw", uniq)
	pw2 := fmt.Sprintf("r3new-%d-pw", uniq)

	if rec := postJSON(t, mux, "/api/auth/register",
		fmt.Sprintf(`{"nama":"Budi","email":%q,"password":%q}`, email, pw1)); rec.Code != http.StatusCreated {
		t.Fatalf("register: status %d: %s", rec.Code, rec.Body)
	}
	if rec := postJSON(t, mux, "/api/auth/register",
		fmt.Sprintf(`{"nama":"Budi","email":%q,"password":%q}`, email, pw1)); rec.Code != http.StatusConflict {
		t.Fatalf("register dobel: status %d, want 409", rec.Code)
	}
	if rec := postJSON(t, mux, "/api/auth/login",
		fmt.Sprintf(`{"email":%q,"password":%q}`, email, "salah-banget-99")); rec.Code != http.StatusUnauthorized {
		t.Fatalf("password salah: status %d, want 401", rec.Code)
	}

	rec := postJSON(t, mux, "/api/auth/login",
		fmt.Sprintf(`{"email":%q,"password":%q}`, email, pw1))
	if rec.Code != http.StatusOK {
		t.Fatalf("login: status %d: %s", rec.Code, rec.Body)
	}
	var login struct {
		Token string `json:"token"`
		User  User   `json:"user"`
	}
	if err := json.Unmarshal(rec.Body.Bytes(), &login); err != nil {
		t.Fatal(err)
	}
	if login.Token == "" || login.User.ID == 0 {
		t.Fatalf("login payload tidak lengkap: %+v", login)
	}

	if rec := postJSON(t, mux, "/api/auth/forgot",
		fmt.Sprintf(`{"email":%q}`, email)); rec.Code != http.StatusOK {
		t.Fatalf("forgot: status %d", rec.Code)
	} else {
		var forgot struct {
			ResetToken string `json:"resetToken"`
		}
		if err := json.Unmarshal(rec.Body.Bytes(), &forgot); err != nil {
			t.Fatal(err)
		}
		if forgot.ResetToken == "" {
			t.Fatalf("forgot tidak mengembalikan resetToken: %s", rec.Body)
		}

		if rec := postJSON(t, mux, "/api/auth/reset",
			fmt.Sprintf(`{"token":%q,"password":%q}`, forgot.ResetToken, pw2)); rec.Code != http.StatusOK {
			t.Fatalf("reset: status %d: %s", rec.Code, rec.Body)
		}
		if rec := postJSON(t, mux, "/api/auth/reset",
			fmt.Sprintf(`{"token":%q,"password":%q}`, forgot.ResetToken, pw2)); rec.Code != http.StatusNotFound {
			t.Fatalf("token bekas: status %d, want 404", rec.Code)
		}
	}

	if rec := postJSON(t, mux, "/api/auth/login",
		fmt.Sprintf(`{"email":%q,"password":%q}`, email, pw2)); rec.Code != http.StatusOK {
		t.Fatalf("login password baru: status %d", rec.Code)
	}
	if rec := postJSON(t, mux, "/api/auth/forgot", `{"email":"tidak-ada@nowhere.id"}`); rec.Code != http.StatusOK {
		t.Fatalf("forgot email asing: status %d, want 200", rec.Code)
	}
}
