package adminuser

import (
	"context"
	"database/sql"
	"fmt"
	"strings"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

var likeEscaper = strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`)

// List returns customers only (admin accounts are never listed), newest first,
// plus the total count for pagination. status and q are optional filters.
func (s *Store) List(ctx context.Context, status, q string, limit, offset int) ([]User, int, error) {
	where := `WHERE NOT is_admin`
	var args []any
	if status != "" {
		args = append(args, status)
		where += fmt.Sprintf(` AND status = $%d`, len(args))
	}
	if q != "" {
		args = append(args, "%"+likeEscaper.Replace(q)+"%")
		n := len(args)
		where += fmt.Sprintf(` AND (nama ILIKE $%d OR email ILIKE $%d OR hp ILIKE $%d)`, n, n, n)
	}

	var total int
	if err := s.DB.QueryRowContext(ctx, `SELECT count(*) FROM users `+where, args...).Scan(&total); err != nil {
		return nil, 0, err
	}

	args = append(args, limit, offset)
	rows, err := s.DB.QueryContext(ctx, fmt.Sprintf(`
		SELECT id, nama, email, hp, status, COALESCE(status_reason, ''), suspended_until
		FROM users %s ORDER BY id DESC LIMIT $%d OFFSET $%d`, where, len(args)-1, len(args)), args...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()

	list := []User{}
	for rows.Next() {
		var u User
		if err := rows.Scan(&u.ID, &u.Nama, &u.Email, &u.Hp, &u.Status, &u.StatusReason, &u.SuspendedUntil); err != nil {
			return nil, 0, err
		}
		list = append(list, u)
	}
	return list, total, rows.Err()
}

// SetStatus never touches admin accounts: for an admin id (or an unknown id)
// it affects 0 rows and returns ErrNotFound.
func (s *Store) SetStatus(ctx context.Context, id int64, in StatusInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE users
		SET status = $1, status_reason = NULLIF($2::text, ''), suspended_until = $3
		WHERE id = $4 AND NOT is_admin`,
		in.Status, in.Reason, in.Until, id))
}
