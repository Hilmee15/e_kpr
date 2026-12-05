package httpx

import (
	"testing"
	"time"

	"github.com/golang-jwt/jwt/v5"
)

const testSecret = "secret-untuk-test-yang-cukup-panjang-32ch"

func TestIssueAndParse(t *testing.T) {
	tok, err := IssueToken([]byte(testSecret), Claims{UserID: 42, Role: "admin"})
	if err != nil {
		t.Fatal(err)
	}
	id, _, ok := parseToken([]byte(testSecret), tok)
	if !ok || id != 42 {
		t.Fatalf("parseToken = (%d, %v), want (42, true)", id, ok)
	}
}

func TestParseRejectsTampered(t *testing.T) {
	tok, _ := IssueToken([]byte(testSecret), Claims{UserID: 42})
	if _, _, ok := parseToken([]byte(testSecret), tok+"x"); ok {
		t.Fatal("token yang diubah harus ditolak")
	}
	if _, _, ok := parseToken([]byte("secret-lain-yang-juga-panjang-32-xx"), tok); ok {
		t.Fatal("token dari secret lain harus ditolak")
	}
}

func TestParseRejectsExpiredAndMissingExp(t *testing.T) {
	key := func(claims jwt.MapClaims) string {
		tok, err := jwt.NewWithClaims(jwt.SigningMethodHS256, claims).SignedString([]byte(testSecret))
		if err != nil {
			t.Fatal(err)
		}
		return tok
	}
	expired := key(jwt.MapClaims{"sub": "1", "exp": jwt.NewNumericDate(time.Now().Add(-time.Minute))})
	if _, _, ok := parseToken([]byte(testSecret), expired); ok {
		t.Fatal("token expired harus ditolak")
	}
	noExp := key(jwt.MapClaims{"sub": "1"})
	if _, _, ok := parseToken([]byte(testSecret), noExp); ok {
		t.Fatal("token tanpa exp harus ditolak")
	}
}

func TestParseRejectsAlgNone(t *testing.T) {
	none := jwt.NewWithClaims(jwt.SigningMethodNone, jwt.MapClaims{"sub": "1", "exp": time.Now().Add(time.Hour).Unix()})
	tok, _ := none.SignedString(jwt.UnsafeAllowNoneSignatureType)
	if _, _, ok := parseToken([]byte(testSecret), tok); ok {
		t.Fatal("alg=none harus ditolak")
	}
}
