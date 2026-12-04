package content

import (
	"context"
	"database/sql"
	"errors"
	"strings"
	"time"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

// scanner is satisfied by both *sql.Row and *sql.Rows.
type scanner interface{ Scan(dest ...any) error }

const articleCols = `id, judul, ringkas, isi, created_at`

func scanArticle(sc scanner) (Article, error) {
	var a Article
	var isi string
	var created time.Time
	if err := sc.Scan(&a.ID, &a.Judul, &a.Ringkas, &isi, &created); err != nil {
		return a, err
	}
	a.Isi = strings.Split(isi, "\n\n")
	a.Tanggal = Tanggal(created)
	return a, nil
}

// ---- articles ----

// ListArticles returns newest first. limit <= 0 means all.
func (s *Store) ListArticles(ctx context.Context, limit int) ([]Article, error) {
	q := `SELECT ` + articleCols + ` FROM articles ORDER BY created_at DESC, id DESC`
	var args []any
	if limit > 0 {
		q += ` LIMIT $1`
		args = append(args, limit)
	}
	rows, err := s.DB.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []Article{}
	for rows.Next() {
		a, err := scanArticle(rows)
		if err != nil {
			return nil, err
		}
		list = append(list, a)
	}
	return list, rows.Err()
}

func (s *Store) GetArticle(ctx context.Context, id int64) (Article, error) {
	a, err := scanArticle(s.DB.QueryRowContext(ctx,
		`SELECT `+articleCols+` FROM articles WHERE id = $1`, id))
	if errors.Is(err, sql.ErrNoRows) {
		return a, apperr.ErrNotFound
	}
	return a, err
}

func (s *Store) CreateArticle(ctx context.Context, in ArticleInput) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx,
		`INSERT INTO articles (judul, ringkas, isi) VALUES ($1, $2, $3) RETURNING id`,
		in.Judul, in.Ringkas, strings.Join(in.Isi, "\n\n")).Scan(&id)
	return id, err
}

func (s *Store) UpdateArticle(ctx context.Context, id int64, in ArticleInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx,
		`UPDATE articles SET judul = $1, ringkas = $2, isi = $3 WHERE id = $4`,
		in.Judul, in.Ringkas, strings.Join(in.Isi, "\n\n"), id))
}

func (s *Store) DeleteArticle(ctx context.Context, id int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `DELETE FROM articles WHERE id = $1`, id))
}

// ---- glossary ----

func scanTerms(rows *sql.Rows, err error) ([]Term, error) {
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []Term{}
	for rows.Next() {
		var t Term
		if err := rows.Scan(&t.ID, &t.Istilah, &t.Arti); err != nil {
			return nil, err
		}
		list = append(list, t)
	}
	return list, rows.Err()
}

var likeEscaper = strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`)

// ListTerms returns terms A-Z; search matches the term or its meaning.
func (s *Store) ListTerms(ctx context.Context, search string) ([]Term, error) {
	q := `SELECT id, istilah, arti FROM glossary_terms`
	var args []any
	if search = strings.TrimSpace(search); search != "" {
		q += ` WHERE istilah ILIKE $1 OR arti ILIKE $1`
		args = append(args, "%"+likeEscaper.Replace(search)+"%")
	}
	q += ` ORDER BY istilah`
	return scanTerms(s.DB.QueryContext(ctx, q, args...))
}

// FeaturedTerms are the first n terms in insertion order (SP3K, AJB, APHT, ...), used on the homepage.
func (s *Store) FeaturedTerms(ctx context.Context, n int) ([]Term, error) {
	return scanTerms(s.DB.QueryContext(ctx,
		`SELECT id, istilah, arti FROM glossary_terms ORDER BY id LIMIT $1`, n))
}

func (s *Store) CreateTerm(ctx context.Context, in TermInput) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx,
		`INSERT INTO glossary_terms (istilah, arti) VALUES ($1, $2) RETURNING id`,
		in.Istilah, in.Arti).Scan(&id)
	return id, apperr.MapPg(err)
}

func (s *Store) UpdateTerm(ctx context.Context, id int64, in TermInput) error {
	return apperr.MapPg(apperr.Affected(s.DB.ExecContext(ctx,
		`UPDATE glossary_terms SET istilah = $1, arti = $2 WHERE id = $3`, in.Istilah, in.Arti, id)))
}

func (s *Store) DeleteTerm(ctx context.Context, id int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `DELETE FROM glossary_terms WHERE id = $1`, id))
}
