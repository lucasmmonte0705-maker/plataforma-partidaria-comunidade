ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'member' CHECK(role IN ('owner','admin','moderator','member'));
UPDATE users SET role='admin' WHERE is_admin=1;
CREATE INDEX IF NOT EXISTS users_role_idx ON users(role);
