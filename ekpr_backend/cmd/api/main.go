package main

import (
	"context"
	"database/sql"
	"log"
	"net/http"
	"os"
	"time"

	_ "github.com/jackc/pgx/v5/stdlib"

	"ekpr-backend/internal/adminuser"
	"ekpr-backend/internal/bank"
	"ekpr-backend/internal/category"
	"ekpr-backend/internal/checklist"
	"ekpr-backend/internal/content"
	"ekpr-backend/internal/dispute"
	"ekpr-backend/internal/home"
	"ekpr-backend/internal/httpx"
	"ekpr-backend/internal/profile"
	"ekpr-backend/internal/simulasi"
)

func main() {
	// 1. Connect to the database
	db, err := sql.Open("pgx", os.Getenv("DATABASE_URL"))
	if err != nil {
		log.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := db.PingContext(ctx); err != nil {
		log.Fatal("db: ", err)
	}

	// 2. Register routes
	mux := http.NewServeMux()
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, _ *http.Request) {
		httpx.JSON(w, http.StatusOK, map[string]string{"status": "ok"})
	})

	bankStore := &bank.Store{DB: db}
	contentStore := &content.Store{DB: db}
	profileStore := &profile.Store{DB: db}

	(&bank.Handler{Store: bankStore}).Register(mux)
	(&content.Handler{Store: contentStore}).Register(mux)
	(&home.Handler{Content: contentStore, Banks: bankStore}).Register(mux)
	(&checklist.Handler{Store: &checklist.Store{DB: db}}).Register(mux)
	(&category.Handler{Store: &category.Store{DB: db}}).Register(mux)
	(&profile.Handler{Store: profileStore}).Register(mux)
	(&dispute.Handler{Store: &dispute.Store{DB: db}}).Register(mux)
	(&adminuser.Handler{Store: &adminuser.Store{DB: db}}).Register(mux)
	(&simulasi.Handler{Banks: bankStore, Profiles: profileStore}).Register(mux) // replaces the old simulasi line

	// 3. Wrap with middleware (the order is: Logger -> Recover -> CORS -> auth -> routes)
	var h http.Handler = mux
	if os.Getenv("DEV_AUTH") == "true" {
		h = httpx.DevAuth(h) // dev only; replace with the real JWT middleware later
	}
	h = httpx.CORS(httpx.Recover(httpx.Logger(h)))

	// 4. Start the server
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	log.Println("listening on :" + port)
	srv := &http.Server{Addr: ":" + port, Handler: h, ReadHeaderTimeout: 5 * time.Second}
	log.Fatal(srv.ListenAndServe())
}
