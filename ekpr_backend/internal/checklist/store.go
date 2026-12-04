package checklist

import (
	"context"
	"database/sql"
)

type Store struct{ DB *sql.DB }

func (s *Store) Get(ctx context.Context, jenis string) ([]string, error) {
	rows, err := s.DB.QueryContext(ctx,
		`SELECT nama FROM checklist_templates WHERE jenis = $1 ORDER BY urutan`, jenis)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []string{}
	for rows.Next() {
		var n string
		if err := rows.Scan(&n); err != nil {
			return nil, err
		}
		list = append(list, n)
	}
	return list, rows.Err()
}

// All returns {"secondary": [...], "baru": [...], "takeover": [...]}.
func (s *Store) All(ctx context.Context) (map[string][]string, error) {
	m := map[string][]string{}
	for _, j := range Jenis {
		m[j] = []string{} // so JSON shows [] and never null
	}
	rows, err := s.DB.QueryContext(ctx,
		`SELECT jenis, nama FROM checklist_templates ORDER BY jenis, urutan`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var j, n string
		if err := rows.Scan(&j, &n); err != nil {
			return nil, err
		}
		m[j] = append(m[j], n)
	}
	return m, rows.Err()
}

// Replace swaps the whole list for one jenis inside a single transaction,
// so a failure halfway never leaves a half-empty checklist.
func (s *Store) Replace(ctx context.Context, jenis string, items []string) error {
	tx, err := s.DB.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback() // does nothing after a successful Commit

	if _, err := tx.ExecContext(ctx, `DELETE FROM checklist_templates WHERE jenis = $1`, jenis); err != nil {
		return err
	}
	for i, nama := range items {
		if _, err := tx.ExecContext(ctx,
			`INSERT INTO checklist_templates (jenis, urutan, nama) VALUES ($1, $2, $3)`,
			jenis, i+1, nama); err != nil {
			return err
		}
	}
	return tx.Commit()
}
