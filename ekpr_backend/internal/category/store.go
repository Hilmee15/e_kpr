package category

import (
	"context"
	"database/sql"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

// List returns categories; onlyActive hides the disabled ones (for the public app).
func (s *Store) List(ctx context.Context, onlyActive bool) ([]Category, error) {
	q := `SELECT id, kode, nama, aktif FROM service_categories`
	if onlyActive {
		q += ` WHERE aktif`
	}
	q += ` ORDER BY id`
	rows, err := s.DB.QueryContext(ctx, q)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	list := []Category{}
	for rows.Next() {
		var c Category
		if err := rows.Scan(&c.ID, &c.Kode, &c.Nama, &c.Aktif); err != nil {
			return nil, err
		}
		list = append(list, c)
	}
	return list, rows.Err()
}

func (s *Store) Create(ctx context.Context, in Input) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx,
		`INSERT INTO service_categories (kode, nama, aktif) VALUES ($1, $2, $3) RETURNING id`,
		in.Kode, in.Nama, *in.Aktif).Scan(&id)
	return id, apperr.MapPg(err)
}

func (s *Store) Update(ctx context.Context, id int64, in Input) error {
	return apperr.MapPg(apperr.Affected(s.DB.ExecContext(ctx,
		`UPDATE service_categories SET kode = $1, nama = $2, aktif = $3 WHERE id = $4`,
		in.Kode, in.Nama, *in.Aktif, id)))
}

func (s *Store) Delete(ctx context.Context, id int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `DELETE FROM service_categories WHERE id = $1`, id))
}
