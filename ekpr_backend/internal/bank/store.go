package bank

import (
	"context"
	"database/sql"
	"errors"

	"ekpr-backend/internal/apperr"
)

type Store struct{ DB *sql.DB }

// List returns every bank with its products (two queries, joined in Go).
func (s *Store) List(ctx context.Context) ([]Bank, error) {
	rows, err := s.DB.QueryContext(ctx, `SELECT id, nama, alamat FROM banks ORDER BY nama`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()

	banks, idx := []Bank{}, map[int64]int{}
	for rows.Next() {
		b := Bank{Produk: []Product{}}
		if err := rows.Scan(&b.ID, &b.Nama, &b.Alamat); err != nil {
			return nil, err
		}
		idx[b.ID] = len(banks)
		banks = append(banks, b)
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}

	pr, err := s.DB.QueryContext(ctx,
		`SELECT id, bank_id, nama, bunga, tenor_max FROM bank_products ORDER BY bunga`)
	if err != nil {
		return nil, err
	}
	defer pr.Close()
	for pr.Next() {
		var p Product
		var bankID int64
		if err := pr.Scan(&p.ID, &bankID, &p.Nama, &p.Bunga, &p.TenorMax); err != nil {
			return nil, err
		}
		if i, ok := idx[bankID]; ok {
			banks[i].Produk = append(banks[i].Produk, p)
		}
	}
	return banks, pr.Err()
}

func (s *Store) Create(ctx context.Context, in BankInput) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx,
		`INSERT INTO banks (nama, alamat) VALUES ($1, $2) RETURNING id`,
		in.Nama, in.Alamat).Scan(&id)
	return id, err
}

func (s *Store) Update(ctx context.Context, id int64, in BankInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx,
		`UPDATE banks SET nama = $1, alamat = $2 WHERE id = $3`, in.Nama, in.Alamat, id))
}

// Delete also removes the bank's products (ON DELETE CASCADE in the schema).
func (s *Store) Delete(ctx context.Context, id int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `DELETE FROM banks WHERE id = $1`, id))
}

// AddProduct returns ErrNotFound when the bank does not exist.
func (s *Store) AddProduct(ctx context.Context, bankID int64, in ProductInput) (int64, error) {
	var id int64
	err := s.DB.QueryRowContext(ctx, `
		INSERT INTO bank_products (bank_id, nama, bunga, tenor_max)
		SELECT $1::bigint, $2::text, $3::numeric, $4::int
		WHERE EXISTS (SELECT 1 FROM banks WHERE id = $1::bigint)
		RETURNING id`, bankID, in.Nama, in.Bunga, in.TenorMax).Scan(&id)
	if errors.Is(err, sql.ErrNoRows) {
		return 0, apperr.ErrNotFound
	}
	return id, err
}

func (s *Store) UpdateProduct(ctx context.Context, bankID, productID int64, in ProductInput) error {
	return apperr.Affected(s.DB.ExecContext(ctx, `
		UPDATE bank_products SET nama = $1, bunga = $2, tenor_max = $3
		WHERE id = $4 AND bank_id = $5`,
		in.Nama, in.Bunga, in.TenorMax, productID, bankID))
}

func (s *Store) DeleteProduct(ctx context.Context, bankID, productID int64) error {
	return apperr.Affected(s.DB.ExecContext(ctx,
		`DELETE FROM bank_products WHERE id = $1 AND bank_id = $2`, productID, bankID))
}
