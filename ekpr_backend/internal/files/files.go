// Package files stores uploaded images on local disk and serves them back
// only to their owner or an admin.
package files

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
)

const MaxUpload = 5 << 20 // 5 MiB per file

var (
	ErrNoFile   = errors.New("file tidak ada")
	ErrTooLarge = errors.New("file terlalu besar")
	// ErrBadType covers both wrong extension and content that is not a real image.
	ErrBadType = errors.New("format file tidak didukung")
)

// allowedName guards the serving endpoint: every stored file gets its name
// from randName, so anything that does not match is a traversal attempt.
var allowedName = regexp.MustCompile(`^[0-9a-f]{32}\.(jpg|png|webp)$`)

func randName(ext string) string {
	buf := make([]byte, 16)
	if _, err := rand.Read(buf); err != nil {
		panic("crypto/rand gagal: " + err.Error())
	}
	return hex.EncodeToString(buf) + ext
}

// Save stores one multipart file field under a random name, checking the
// real image type from magic bytes, never from the client-provided name.
func Save(w http.ResponseWriter, r *http.Request, field, dir string) (string, error) {
	r.Body = http.MaxBytesReader(w, r.Body, MaxUpload)
	if err := r.ParseMultipartForm(MaxUpload); err != nil {
		return "", ErrTooLarge
	}
	file, _, err := r.FormFile(field)
	if err != nil {
		if errors.Is(err, http.ErrMissingFile) {
			return "", ErrNoFile
		}
		return "", ErrNoFile
	}
	defer file.Close()

	head := make([]byte, 12)
	n, _ := io.ReadFull(file, head)
	ext := sniff(head[:n])
	if ext == "" {
		return "", ErrBadType
	}
	if _, err := file.Seek(0, io.SeekStart); err != nil {
		return "", err
	}

	name := randName(ext)
	dst := filepath.Join(dir, name)
	f, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o600)
	if err != nil {
		return "", err
	}
	defer f.Close()
	if _, err := io.Copy(f, file); err != nil {
		os.Remove(dst)
		return "", err
	}
	return name, nil
}

// sniff maps the magic bytes to an extension, "" when unsupported.
func sniff(head []byte) string {
	switch {
	case len(head) >= 3 && head[0] == 0xFF && head[1] == 0xD8 && head[2] == 0xFF:
		return ".jpg"
	case len(head) >= 8 && string(head[:8]) == "\x89PNG\r\n\x1a\n":
		return ".png"
	case len(head) >= 12 && string(head[:4]) == "RIFF" && string(head[8:]) == "WEBP":
		return ".webp"
	}
	return ""
}

// URL turns a stored name into the API path the app loads it from.
func URL(name string) string {
	if name == "" {
		return ""
	}
	return "/api/files/" + name
}
