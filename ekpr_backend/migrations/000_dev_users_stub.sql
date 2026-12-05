CREATE TABLE IF NOT EXISTS users (
  id       BIGSERIAL PRIMARY KEY,
  nama     TEXT NOT NULL,
  email    TEXT NOT NULL UNIQUE,
  hp       TEXT NOT NULL DEFAULT '',
  is_admin BOOLEAN NOT NULL DEFAULT false
);

INSERT INTO users (nama, email, hp, is_admin) VALUES
  ('Admin E-KPR',  'admin@ekpr.id', '0811-0000-0000', true),
  ('Nasabah Demo', 'demo@ekpr.id',  '0812-0000-0001', false);