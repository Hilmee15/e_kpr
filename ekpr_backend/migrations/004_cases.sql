-- Identity verification, KPR cases with their document checklist, and user
-- notifications. Document status flow: belum -> menunggu -> lolos/ditolak.
-- Verification flow: menunggu -> lolos/ditolak (ditolak may resubmit).

CREATE TABLE verifications (
  id          BIGSERIAL PRIMARY KEY,
  user_id     BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  ktp_path    TEXT NOT NULL,
  selfie_path TEXT NOT NULL,
  status      TEXT NOT NULL DEFAULT 'menunggu'
              CHECK (status IN ('menunggu','lolos','ditolak')),
  admin_note  TEXT NOT NULL DEFAULT '',
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE cases (
  id         BIGSERIAL PRIMARY KEY,
  user_id    BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  jenis      TEXT NOT NULL CHECK (jenis IN ('secondary','baru','takeover')),
  rumah      TEXT NOT NULL,
  harga      BIGINT NOT NULL DEFAULT 0,
  stage      INT NOT NULL DEFAULT 1
             CHECK (stage BETWEEN 1 AND 7),
  selesai    BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX cases_user_idx ON cases (user_id, created_at DESC);

CREATE TABLE case_documents (
  id         BIGSERIAL PRIMARY KEY,
  case_id    BIGINT NOT NULL REFERENCES cases(id) ON DELETE CASCADE,
  urutan     INT NOT NULL,
  nama       TEXT NOT NULL,
  file_path  TEXT NOT NULL DEFAULT '',
  status     TEXT NOT NULL DEFAULT 'belum'
             CHECK (status IN ('belum','menunggu','lolos','ditolak')),
  admin_note TEXT NOT NULL DEFAULT '',
  UNIQUE (case_id, urutan)
);

CREATE TABLE notifications (
  id         BIGSERIAL PRIMARY KEY,
  user_id    BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  judul      TEXT NOT NULL,
  isi        TEXT NOT NULL,
  dibaca     BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
