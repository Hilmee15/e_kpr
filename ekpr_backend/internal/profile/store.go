package profile

import (
	"context"
	"database/sql"
	"errors"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

// Get joins the users table (name, email, phone) with the profile row.
// A user who never saved a profile gets empty strings and zeros.
func (s *Store) Get(ctx context.Context, userID int64) (Profile, error) {
	var p Profile
	var isAdmin bool
	err := s.DB.QueryRowContext(ctx, `
		SELECT u.id, u.nama, u.email, u.hp,
		       COALESCE(p.alamat, ''), COALESCE(p.pekerjaan, ''),
		       COALESCE(p.penghasilan, 0), COALESCE(p.pengeluaran, 0), u.is_admin
		FROM users u LEFT JOIN user_profiles p ON p.user_id = u.id
		WHERE u.id = $1`, userID).
		Scan(&p.ID, &p.Nama, &p.Email, &p.Hp, &p.Alamat, &p.Pekerjaan, &p.Penghasilan, &p.Pengeluaran, &isAdmin)
	if errors.Is(err, sql.ErrNoRows) {
		return p, apperr.ErrNotFound
	}
	if err != nil {
		return p, err
	}
	if isAdmin {
		p.Role = "admin"
	} else {
		p.Role = "user"
	}
	return p, nil
}

// Income returns zeros when the user has no profile yet.
func (s *Store) Income(ctx context.Context, userID int64) (Income, error) {
	var in Income
	err := s.DB.QueryRowContext(ctx,
		`SELECT penghasilan, pengeluaran FROM user_profiles WHERE user_id = $1`, userID).
		Scan(&in.Penghasilan, &in.Pengeluaran)
	if errors.Is(err, sql.ErrNoRows) {
		return Income{}, nil
	}
	return in, err
}

// Update changes the identity fields in users and the rest in user_profiles,
// in one transaction (both succeed or neither does).
func (s *Store) Update(ctx context.Context, userID int64, in UpdateInput) error {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()

	if err := apperr.MapPg(apperr.Affected(tx.ExecContext(ctx,
		`UPDATE users SET nama = $1, email = $2, hp = $3 WHERE id = $4`,
		in.Nama, in.Email, in.Hp, userID))); err != nil {
		return err
	}
	if _, err := tx.ExecContext(ctx, `
		INSERT INTO user_profiles (user_id, alamat, pekerjaan, penghasilan, pengeluaran)
		VALUES ($1, $2, $3, $4, $5)
		ON CONFLICT (user_id) DO UPDATE SET
			alamat = EXCLUDED.alamat, pekerjaan = EXCLUDED.pekerjaan,
			penghasilan = EXCLUDED.penghasilan, pengeluaran = EXCLUDED.pengeluaran,
			updated_at = now()`,
		userID, in.Alamat, in.Pekerjaan, in.Penghasilan, in.Pengeluaran); err != nil {
		return err
	}
	return tx.Commit()
}
