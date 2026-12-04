-- Real auth replaces the dev users stub. Seed accounts start WITHOUT a
-- usable password: set ADMIN_SEED_PASSWORD (and DEMO_SEED_PASSWORD) in the
-- server environment to provision them at startup. Reset tokens are stored
-- hashed (a DB leak must not leak usable tokens).
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS password_hash TEXT NOT NULL DEFAULT '';

CREATE TABLE password_resets (
  id         BIGSERIAL PRIMARY KEY,
  user_id    BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  token_hash TEXT NOT NULL UNIQUE,
  expires_at TIMESTAMPTZ NOT NULL,
  used       BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
