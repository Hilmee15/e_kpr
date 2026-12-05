package casefile

import (
	"context"
	"database/sql"
	"errors"

	"ekpr-backend/internal/apperr"
	"ekpr-backend/internal/files"
)

type Store struct{ DB *sql.DB }

const caseCols = `id, created_at, jenis, rumah, harga, stage, selesai`

func scanCase(row interface{ Scan(...any) error }) (Case, error) {
	var (
		c       Case
		created string
		selesai bool
	)
	if err := row.Scan(&c.ID, &created, &c.Jenis, &c.Rumah, &c.Harga, &c.Stage, &selesai); err != nil {
		return Case{}, err
	}
	c.Selesai = selesai
	c.Ref = buildRef(c.ID, created)
	c.CreatedAt = created
	return c, nil
}

func scanDoc(row interface{ Scan(...any) error }) (Document, error) {
	var (
		d    Document
		name string
	)
	err := row.Scan(&d.ID, &d.Urutan, &d.Nama, &d.Status, &d.AdminNote, &name)
	if err != nil {
		return Document{}, err
	}
	d.FileURL = files.URL(name)
	return d, nil
}

// CreateWithDocuments snapshots the checklist for the chosen jenis at case
// creation time, so later checklist edits never change an open case.
func (s *Store) CreateWithDocuments(ctx context.Context, userID int64, in CreateInput, docNames []string) (Case, error) {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return Case{}, err
	}
	defer tx.Rollback()

	var id int64
	var created string
	err = tx.QueryRowContext(ctx, `
		INSERT INTO cases (user_id, jenis, rumah, harga)
		VALUES ($1, $2, $3, $4) RETURNING id, created_at`,
		userID, in.Jenis, in.Rumah, in.Harga).Scan(&id, &created)
	if err != nil {
		return Case{}, err
	}
	for i, nama := range docNames {
		if _, err := tx.ExecContext(ctx, `
			INSERT INTO case_documents (case_id, urutan, nama) VALUES ($1, $2, $3)`,
			id, i+1, nama); err != nil {
			return Case{}, err
		}
	}
	c, err := scanCase(tx.QueryRowContext(ctx,
		`SELECT `+caseCols+` FROM cases WHERE id = $1`, id))
	if err != nil {
		return Case{}, err
	}
	if err := tx.Commit(); err != nil {
		return Case{}, err
	}
	if c.Dokumen, err = s.documents(ctx, id); err != nil {
		return Case{}, err
	}
	return c, nil
}

func (s *Store) list(ctx context.Context, where string, args ...any) ([]Case, error) {
	rows, err := s.DB.QueryContext(ctx,
		`SELECT `+caseCols+` FROM cases `+where+` ORDER BY created_at DESC`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Case{}
	for rows.Next() {
		c, err := scanCase(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, c)
	}
	return out, rows.Err()
}

// List returns only the requester's cases (user filter lives in the WHERE,
// never in Go code, so one user cannot see another's cases).
func (s *Store) List(ctx context.Context, userID int64) ([]Case, error) {
	return s.list(ctx, `WHERE user_id = $1`, userID)
}

// ListAll is the admin view: every case with the owner's name and email.
func (s *Store) ListAll(ctx context.Context) ([]AdminRow, error) {
	rows, err := s.DB.QueryContext(ctx, `
		SELECT c.id, c.created_at, c.jenis, c.rumah, c.harga, c.stage, c.selesai,
		       u.nama, u.email
		FROM cases c JOIN users u ON u.id = c.user_id
		ORDER BY c.created_at DESC`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []AdminRow{}
	for rows.Next() {
		var (
			r       AdminRow
			created string
		)
		if err := rows.Scan(&r.ID, &created, &r.Jenis, &r.Rumah, &r.Harga, &r.Stage, &r.Selesai, &r.UserNama, &r.UserEmail); err != nil {
			return nil, err
		}
		r.Ref = buildRef(r.ID, created)
		out = append(out, r)
	}
	return out, rows.Err()
}

// Get returns the case with its documents. userID is part of the WHERE for
// user calls; pass 0 for the admin view (cases always have a positive id).
func (s *Store) Get(ctx context.Context, userID, caseID int64) (Case, []Document, error) {
	q := `SELECT ` + caseCols + ` FROM cases WHERE id = $1`
	args := []any{caseID}
	if userID > 0 {
		q += ` AND user_id = $2`
		args = append(args, userID)
	}
	c, err := scanCase(s.DB.QueryRowContext(ctx, q, args...))
	if errors.Is(err, sql.ErrNoRows) {
		return Case{}, nil, apperr.ErrNotFound
	}
	if err != nil {
		return Case{}, nil, err
	}
	docs, err := s.documents(ctx, caseID)
	if err != nil {
		return Case{}, nil, err
	}
	c.Dokumen = docs
	return c, docs, nil
}

func (s *Store) documents(ctx context.Context, caseID int64) ([]Document, error) {
	rows, err := s.DB.QueryContext(ctx, `
		SELECT id, urutan, nama, status, admin_note, file_path
		FROM case_documents WHERE case_id = $1 ORDER BY urutan`, caseID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	docs := []Document{}
	for rows.Next() {
		d, err := scanDoc(rows)
		if err != nil {
			return nil, err
		}
		docs = append(docs, d)
	}
	return docs, rows.Err()
}

// UploadDoc stores the file name on a document slot. The status guard keeps
// approved (lolos) documents from being silently replaced.
func (s *Store) UploadDoc(ctx context.Context, caseID, docID int64, fileName string) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE case_documents SET file_path = $3, status = 'menunggu', admin_note = ''
		WHERE id = $2 AND case_id = $1 AND status IN ('belum','menunggu','ditolak')`,
		caseID, docID, fileName))
}

// DecideDoc sets the admin verdict on one document and returns the case
// owner, the document name and the case ref for the notification.
func (s *Store) DecideDoc(ctx context.Context, caseID, docID int64, status, note string) (userID int64, docNama, ref string, err error) {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return 0, "", "", err
	}
	defer tx.Rollback()

	var created string
	err = tx.QueryRowContext(ctx, `
		SELECT c.user_id, cd.nama, c.created_at
		FROM case_documents cd JOIN cases c ON c.id = cd.case_id
		WHERE cd.id = $2 AND cd.case_id = $1 AND cd.file_path <> ''`, caseID, docID).
		Scan(&userID, &docNama, &created)
	if errors.Is(err, sql.ErrNoRows) {
		return 0, "", "", apperr.ErrNotFound
	}
	if err != nil {
		return 0, "", "", err
	}
	if _, err := tx.ExecContext(ctx, `
		UPDATE case_documents SET status = $3, admin_note = $4
		WHERE id = $2 AND case_id = $1`, caseID, docID, status, note); err != nil {
		return 0, "", "", err
	}
	return userID, docNama, buildRef(caseID, created), tx.Commit()
}

// SetStage moves the case to an explicit stage (1..7); selesai ends tracking.
func (s *Store) SetStage(ctx context.Context, caseID int64, in StageInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE cases SET stage = $2, selesai = $3, updated_at = now()
		WHERE id = $1`, caseID, in.Stage, in.Selesai))
}
