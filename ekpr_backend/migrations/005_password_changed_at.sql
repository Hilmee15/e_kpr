-- JWTs issued before the last password change are rejected by the auth
-- middleware, so resetting a password revokes existing sessions.
ALTER TABLE users
  ADD COLUMN IF NOT EXISTS password_changed_at TIMESTAMPTZ;
