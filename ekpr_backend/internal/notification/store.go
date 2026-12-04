package notification

import (
	"context"
	"database/sql"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

type Notification struct {
	ID        int64  `json:"id,string"`
	Judul     string `json:"judul"`
	Isi       string `json:"isi"`
	Dibaca    bool   `json:"dibaca"`
	CreatedAt string `json:"createdAt"`
}

// Notify writes one notification. Callers in verification and casefile use it
// to tell the user about review decisions.
func (s *Store) Notify(ctx context.Context, userID int64, judul, isi string) {
	// A failed notification must never fail the decision that caused it,
	// so the error is swallowed on purpose.
	_, _ = s.DB.ExecContext(ctx,
		`INSERT INTO notifications (user_id, judul, isi) VALUES ($1, $2, $3)`,
		userID, judul, isi)
}

func (s *Store) List(ctx context.Context, userID int64) ([]Notification, error) {
	rows, err := s.DB.QueryContext(ctx, `
		SELECT id, judul, isi, dibaca, created_at FROM notifications
		WHERE user_id = $1 ORDER BY created_at DESC LIMIT 50`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	items := []Notification{}
	for rows.Next() {
		var n Notification
		if err := rows.Scan(&n.ID, &n.Judul, &n.Isi, &n.Dibaca, &n.CreatedAt); err != nil {
			return nil, err
		}
		items = append(items, n)
	}
	return items, rows.Err()
}

// MarkRead only touches rows owned by the requester (anti-IDOR in the WHERE).
func (s *Store) MarkRead(ctx context.Context, userID, id int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx,
		`UPDATE notifications SET dibaca = true WHERE id = $1 AND user_id = $2`, id, userID))
}
