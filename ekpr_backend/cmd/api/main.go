package main

import (
	"context"
	"database/sql"
	"log"
	"net/http"
	"os"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"
	"golang.org/x/crypto/bcrypt"

	"ekpr-backend/internal/adminuser"
	"ekpr-backend/internal/auth"
	"ekpr-backend/internal/bank"
	"ekpr-backend/internal/casefile"
	"ekpr-backend/internal/category"
	"ekpr-backend/internal/checklist"
	"ekpr-backend/internal/content"
	"ekpr-backend/internal/dispute"
	"ekpr-backend/internal/files"
	"ekpr-backend/internal/home"
	"ekpr-backend/internal/httpx"
	"ekpr-backend/internal/notification"
	"ekpr-backend/internal/profile"
	"ekpr-backend/internal/simulasi"
	"ekpr-backend/internal/verification"
)

func main() {
	// JWT_SECRET has no default on purpose: a missing secret must stop the
	// server instead of silently falling back to a development key.
	secret := []byte(os.Getenv("JWT_SECRET"))
	if len(secret) < 32 {
		log.Fatal("JWT_SECRET wajib diisi, minimal 32 karakter")
	}

	// 1. Connect to the database
	db, err := sql.Open("pgx", os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	db.SetMaxOpenConns(10)
	db.SetMaxIdleConns(5)
	db.SetConnMaxLifetime(30 * time.Minute)
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := db.PingContext(ctx); err != nil {
		log.Fatal("db: ", err)
	}

	// Seed accounts start without a password; the operator provisions them
	// here. Without ADMIN_SEED_PASSWORD there is no admin login at all, which
	// is the safe default for a fresh deployment.
	authStore := &auth.Store{DB: db}
	for _, seed := range []struct{ email, password string }{
		{"admin@ekpr.id", os.Getenv("ADMIN_SEED_PASSWORD")},
		{"demo@ekpr.id", os.Getenv("DEMO_SEED_PASSWORD")},
	} {
		if seed.password == "" {
			continue
		}
		hash, err := bcrypt.GenerateFromPassword([]byte(seed.password), bcrypt.DefaultCost)
		if err != nil {
			log.Fatal("seed: ", err)
		}
		if err := authStore.SetPasswordIfEmpty(ctx, seed.email, string(hash)); err != nil {
			log.Fatal("seed: ", err)
		}
	}
	if os.Getenv("RESET_TOKEN_DEV_MODE") == "true" {
		log.Print("PERINGATAN: RESET_TOKEN_DEV_MODE aktif, token reset dikirim di response HTTP. Jangan dipakai di luar pengembangan.")
	}

	// 2. Register routes
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		httpx.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})

	bankStore := &bank.Store{DB: db}
	contentStore := &content.Store{DB: db}
	profileStore := &profile.Store{DB: db}
	checklistStore := &checklist.Store{DB: db}
	notifStore := &notification.Store{DB: db}

	uploadDir := os.Getenv("UPLOAD_DIR")
	if uploadDir == "" {
		uploadDir = "uploads"
	}
	if err := os.MkdirAll(uploadDir, 0o700); err != nil {
		log.Fatal("uploads: ", err)
	}

	(&auth.Handler{
		Store:            authStore,
		Secret:           secret,
		ReturnResetToken: os.Getenv("RESET_TOKEN_DEV_MODE") == "true",
		Limit:            httpx.LimitAuth(30, time.Minute),
	}).Register(mux)
	(&files.Handler{DB: db, Dir: uploadDir}).Register(mux)
	(&verification.Handler{
		Store:  &verification.Store{DB: db},
		Notify: notifStore,
		Dir:    uploadDir,
	}).Register(mux)
	(&casefile.Handler{
		Store:      &casefile.Store{DB: db},
		Checklists: checklistStore,
		Notify:     notifStore,
		Dir:        uploadDir,
	}).Register(mux)
	(&notification.Handler{Store: notifStore}).Register(mux)
	(&bank.Handler{Store: bankStore}).Register(mux)
	(&content.Handler{Store: contentStore}).Register(mux)
	(&home.Handler{Content: contentStore, Banks: bankStore}).Register(mux)
	(&checklist.Handler{Store: checklistStore}).Register(mux)
	(&category.Handler{Store: &category.Store{DB: db}}).Register(mux)
	(&profile.Handler{Store: profileStore}).Register(mux)
	(&dispute.Handler{Store: &dispute.Store{DB: db}}).Register(mux)
	(&adminuser.Handler{Store: &adminuser.Store{DB: db}}).Register(mux)
	(&simulasi.Handler{Banks: bankStore, Profiles: profileStore}).Register(mux)

	// 3. Wrap with middleware (the order is: Logger -> Recover -> CORS -> auth -> routes)
	h := httpx.CORS(httpx.Recover(httpx.Logger(httpx.Auth(db, secret)(mux))))

	// 4. Start the server
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Println("listening on :" + port)
	srv := &http.Server{Addr: ":" + port, Handler: h, ReadHeaderTimeout: 5 * time.Second}
	log.Fatal(srv.ListenAndServe())
}
