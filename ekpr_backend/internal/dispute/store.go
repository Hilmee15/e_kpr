package dispute

import (
	"context"
	"database/sql"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

const selectBase = `
	SELECT d.id, d.user_id, u.nama, COALESCE(d.case_ref, ''), d.subjek, d.isi,
	       d.status, COALESCE(d.admin_note, ''), d.created_at, d.updated_at
	FROM disputes d JOIN users u ON u.id = d.user_id `

// list runs selectBase + a fixed WHERE clause written in this file (never user text).
func (s *Store) list(ctx context.Context, where string, args ...any) ([]Dispute, error) {
	rows, err := s.DB.QueryContext(ctx, selectBase+where+` ORDER BY d.created_at DESC, d.id DESC`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []Dispute{}
	for rows.Next() {
		var d Dispute
		if err := rows.Scan(&d.ID, &d.UserID, &d.UserNama, &d.CaseRef, &d.Subjek, &d.Isi,
			&d.Status, &d.AdminNote, &d.CreatedAt, &d.UpdatedAt); err != nil {
			return nil, err
		}
		list = append(list, d)
	}
	return list, rows.Err()
}

func (s *Store) ListByUser(ctx context.Context, userID int64) ([]Dispute, error) {
	return s.list(ctx, `WHERE d.user_id = $1`, userID)
}

// ListAll is for admins; status "" means every status.
func (s *Store) ListAll(ctx context.Context, status string) ([]Dispute, error) {
	return s.list(ctx, `WHERE ($1::text = '' OR d.status = $1::text)`, status)
}

func (s *Store) Create(ctx context.Context, userID int64, in CreateInput) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx, `
		INSERT INTO disputes (user_id, case_ref, subjek, isi)
		VALUES ($1, NULLIF($2::text, ''), $3, $4) RETURNING id`,
		userID, in.CaseRef, in.Subjek, in.Isi).Scan(&id)
	return id, err
}

func (s *Store) Handle(ctx context.Context, id, adminID int64, in HandleInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE disputes
		SET status = $1, admin_note = NULLIF($2::text, ''), handled_by = $3, updated_at = now()
		WHERE id = $4`, in.Status, in.AdminNote, adminID, id))
}
