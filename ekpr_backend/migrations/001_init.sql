ALTER TABLE users
  ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'active'
    CHECK (status IN ('active','suspended','banned')),
  ADD COLUMN IF NOT EXISTS status_reason TEXT,
  ADD COLUMN IF NOT EXISTS suspended_until TIMESTAMPTZ;

CREATE TABLE user_profiles (
  user_id     BIGINT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  alamat      TEXT   NOT NULL DEFAULT '',
  pekerjaan   TEXT   NOT NULL DEFAULT '',
  penghasilan BIGINT NOT NULL DEFAULT 0 CHECK (penghasilan >= 0),
  pengeluaran BIGINT NOT NULL DEFAULT 0 CHECK (pengeluaran >= 0),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE banks (
  id BIGSERIAL PRIMARY KEY,
  nama TEXT NOT NULL,
  alamat TEXT NOT NULL DEFAULT ''
);
CREATE TABLE bank_products (
  id BIGSERIAL PRIMARY KEY,
  bank_id BIGINT NOT NULL REFERENCES banks(id) ON DELETE CASCADE,
  nama TEXT NOT NULL,
  bunga NUMERIC(5,2) NOT NULL CHECK (bunga > 0),
  tenor_max INT NOT NULL CHECK (tenor_max BETWEEN 1 AND 30)
);

CREATE TABLE checklist_templates (
  id BIGSERIAL PRIMARY KEY,
  jenis TEXT NOT NULL CHECK (jenis IN ('secondary','baru','takeover')),
  urutan INT NOT NULL,
  nama TEXT NOT NULL,
  UNIQUE (jenis, urutan)
);

CREATE TABLE service_categories (
  id BIGSERIAL PRIMARY KEY,
  kode TEXT NOT NULL UNIQUE,
  nama TEXT NOT NULL,
  aktif BOOLEAN NOT NULL DEFAULT true
);

CREATE TABLE articles (
  id BIGSERIAL PRIMARY KEY,
  judul TEXT NOT NULL,
  ringkas TEXT NOT NULL,
  isi TEXT NOT NULL,                  -- paragraphs separated by a blank line
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE glossary_terms (
  id BIGSERIAL PRIMARY KEY,
  istilah TEXT NOT NULL UNIQUE,
  arti TEXT NOT NULL
);

CREATE TABLE disputes (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  case_ref TEXT,                      -- e.g. KPR-2611-0001, no FK on purpose
  subjek TEXT NOT NULL,
  isi TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'open'
    CHECK (status IN ('open','in_review','resolved','rejected')),
  admin_note TEXT,
  handled_by BIGINT REFERENCES users(id),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);