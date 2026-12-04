package verification

import (
	"context"
	"database/sql"
	"errors"

	"ekpr-backend/internal/apperr"
	"ekpr-backend/internal/files"
)

type Store struct{ DB *sql.DB }

func scanVerification(row interface{ Scan(...any) error }) (Verification, error) {
	var (
		v          Verification
		ktpName    string
		selfieName string
	)
	err := row.Scan(&v.ID, &v.Status, &v.AdminNote, &ktpName, &selfieName)
	if err != nil {
		return Verification{}, err
	}
	v.KTPURL = files.URL(ktpName)
	v.SelfieURL = files.URL(selfieName)
	return v, nil
}

const selectCols = `id, status, admin_note, ktp_path, selfie_path`

// Get returns (verification, true) or (zero, false) when the user has not
// submitted one yet.
func (s *Store) Get(ctx context.Context, userID int64) (Verification, bool, error) {
	v, err := scanVerification(s.DB.QueryRowContext(ctx,
		`SELECT `+selectCols+` FROM verifications WHERE user_id = $1`, userID))
	if errors.Is(err, sql.ErrNoRows) {
		return Verification{}, false, nil
	}
	if err != nil {
		return Verification{}, false, err
	}
	return v, true, nil
}

// StatusOf returns ("", false) when the user has no verification row yet.
func (s *Store) StatusOf(ctx context.Context, userID int64) (string, bool, error) {
	var status string
	err := s.DB.QueryRowContext(ctx,
		`SELECT status FROM verifications WHERE user_id = $1`, userID).Scan(&status)
	if errors.Is(err, sql.ErrNoRows) {
		return "", false, nil
	}
	if err != nil {
		return "", false, err
	}
	return status, true, nil
}

// Submit menyimpan pengajuan baru atau mereset yang ditolak; yang masih
// menunggu atau sudah lolos tidak boleh ditimpa (ErrDuplicate).
func (s *Store) Submit(ctx context.Context, userID int64, ktpName, selfieName string) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx, `
		INSERT INTO verifications (user_id, ktp_path, selfie_path)
		VALUES ($1, $2, $3)
		ON CONFLICT (user_id) DO UPDATE
		  SET ktp_path = $2, selfie_path = $3, status = 'menunggu',
		      admin_note = '', updated_at = now()
		WHERE verifications.status = 'ditolak'
		RETURNING id`, userID, ktpName, selfieName).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		return 0, apperr.ErrDuplicate // pending or passed verification exists
	}
	return id, apperr.MapPg(err)
}

func (s *Store) List(ctx context.Context, status string) ([]AdminRow, error) {
	q := `SELECT v.id, v.status, v.admin_note, v.ktp_path, v.selfie_path, u.nama, u.email
		FROM verifications v JOIN users u ON u.id = v.user_id`
	args := []any{}
	if status != "" {
		q += ` WHERE v.status = $1`
		args = append(args, status)
	}
	q += ` ORDER BY v.updated_at DESC`
	rows, err := s.DB.QueryContext(ctx, q, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []AdminRow{}
	for rows.Next() {
		var (
			r          AdminRow
			ktpName    string
			selfieName string
		)
		if err := rows.Scan(&r.ID, &r.Status, &r.AdminNote, &ktpName, &selfieName, &r.UserNama, &r.UserEmail); err != nil {
			return nil, err
		}
		r.KTPURL = files.URL(ktpName)
		r.SelfieURL = files.URL(selfieName)
		out = append(out, r)
	}
	return out, rows.Err()
}

// Decide sets the review result. The caller has validated status and note.
func (s *Store) Decide(ctx context.Context, id int64, status, note string) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE verifications SET status = $2, admin_note = $3, updated_at = now()
		WHERE id = $1 AND status = 'menunggu'`, id, status, note))
}

// OwnerOf returns the user id a verification row belongs to; used when
// composing the decision notification.
func (s *Store) OwnerOf(ctx context.Context, id int64) (int64, string, error) {
	var (
		userID int64
		nama   string
	)
	err := s.DB.QueryRowContext(ctx, `
		SELECT v.user_id, u.nama FROM verifications v
		JOIN users u ON u.id = v.user_id WHERE v.id = $1`, id).Scan(&userID, &nama)
	if errors.Is(err, sql.ErrNoRows) {
		return 0, "", apperr.ErrNotFound
	}
	return userID, nama, err
}
