package main

import (
	"database/sql"
	"log"
	"os"
	"path/filepath"
	"sort"

	_ "github.com/jackc/pgx/v5/stdlib"
)

func main() {
	db, err := sql.Open("pgx", os.Getenv("DATABASE_URL"))
	check(err)
	defer db.Close()

	_, err = db.Exec(`CREATE TABLE IF NOT EXISTS schema_migrations (
		name TEXT PRIMARY KEY, applied_at TIMESTAMPTZ NOT NULL DEFAULT now())`)
	check(err)

	files, err := filepath.Glob("migrations/*.sql")
	check(err)
	sort.Strings(files)

	for _, f := range files {
		name := filepath.Base(f)
		var done bool
		check(db.QueryRow(`SELECT EXISTS (SELECT 1 FROM schema_migrations WHERE name = $1)`, name).Scan(&done))
		if done {
			log.Println("skip   ", name)
			continue
		}
		body, err := os.ReadFile(f)
		check(err)

		tx, err := db.Begin()
		check(err)
		if _, err := tx.Exec(string(body)); err != nil {
			tx.Rollback()
			log.Fatalf("%s failed: %v", name, err)
		}
		if _, err := tx.Exec(`INSERT INTO schema_migrations (name) VALUES ($1)`, name); err != nil {
			tx.Rollback()
			log.Fatal(err)
		}
		check(tx.Commit())
		log.Println("applied", name)
	}
}

func check(err error) {
	if err != nil {
		log.Fatal(err)
	}
}
