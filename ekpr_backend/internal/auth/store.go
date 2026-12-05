package auth

import (
	"context"
	"database/sql"
	"errors"
	"time"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

// account is the login-time view of a users row, including the fields the
// API never returns directly.
type account struct {
	User
	passwordHash   string
	status         string
	suspendedUntil sql.NullTime
}

const selectAccount = `SELECT id, nama, email, hp, is_admin, status, suspended_until, password_hash
	FROM users WHERE email = $1`

func scanAccount(row *sql.Row) (account, error) {
	var (
		a       account
		isAdmin bool
	)
	err := row.Scan(&a.ID, &a.Nama, &a.Email, &a.HP, &isAdmin, &a.status, &a.suspendedUntil, &a.passwordHash)
	if err != nil {
		return account{}, err
	}
	if isAdmin {
		a.Role = "admin"
	} else {
		a.Role = "user"
	}
	return a, nil
}

func (s *Store) Create(ctx context.Context, nama, email, hp, passwordHash string) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx,
		`INSERT INTO users (nama, email, hp, password_hash) VALUES ($1, $2, $3, $4) RETURNING id`,
		nama, email, hp, passwordHash).Scan(&id)
	return id, apperr.MapPg(err)
}

// ByEmail returns ErrNotFound when no account uses the email.
func (s *Store) ByEmail(ctx context.Context, email string) (account, error) {
	a, err := scanAccount(s.DB.QueryRowContext(ctx, selectAccount, email))
	if errors.Is(err, sql.ErrNoRows) {
		return account{}, apperr.ErrNotFound
	}
	return a, err
}

// SetPasswordIfEmpty provisions a seed account the operator named through
// ADMIN_SEED_PASSWORD/DEMO_SEED_PASSWORD. An account that already has a
// password is left alone (0 rows affected is success here), so restarts
// never overwrite a rotated credential.
func (s *Store) SetPasswordIfEmpty(ctx context.Context, email, passwordHash string) error {
	_, err := s.DB.ExecContext(ctx, `
		UPDATE users SET password_hash = $1, password_changed_at = now()
		WHERE email = $2 AND password_hash = ''`, passwordHash, email)
	return err
}

// blockedNow mirrors the middleware rule: banned, or suspended with no end or
// an end still in the future. A stale suspension means the account is usable.
func (a account) blockedNow() bool {
	if a.status == "banned" {
		return true
	}
	return a.status == "suspended" &&
		(!a.suspendedUntil.Valid || a.suspendedUntil.Time.After(time.Now()))
}

// CreateReset stores a reset token (already hashed) valid until expiresAt.
func (s *Store) CreateReset(ctx context.Context, userID int64, tokenHash string, expiresAt time.Time) error {
	_, err := s.DB.ExecContext(ctx, `
		INSERT INTO password_resets (user_id, token_hash, expires_at)
		VALUES ($1, $2, $3)`, userID, tokenHash, expiresAt)
	return err
}

// ValidReset maps a still-valid token hash to (reset row id, user id).
// Invalid here means not found, already used, or expired: all become ErrNotFound.
func (s *Store) ValidReset(ctx context.Context, tokenHash string) (resetID, userID int64, err error) {
	err = s.DB.QueryRowContext(ctx, `
		SELECT id, user_id FROM password_resets
		WHERE token_hash = $1 AND NOT used AND expires_at > now()`, tokenHash).
		Scan(&resetID, &userID)
	if errors.Is(err, sql.ErrNoRows) {
		return 0, 0, apperr.ErrNotFound
	}
	return resetID, userID, err
}

// ResetPassword swaps the password, burns the token, and stamps
// password_changed_at (which revokes existing JWTs) in one transaction.
func (s *Store) ResetPassword(ctx context.Context, resetID, userID int64, passwordHash string) error {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	if _, err := tx.ExecContext(ctx, `
		UPDATE users SET password_hash = $1, password_changed_at = now() WHERE id = $2`,
		passwordHash, userID); err != nil {
		return err
	}
	if _, err := tx.ExecContext(ctx,
		`UPDATE password_resets SET used = true WHERE id = $1`, resetID); err != nil {
		return err
	}
	return tx.Commit()
}
