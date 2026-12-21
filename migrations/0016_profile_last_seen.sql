-- Última atividade pública para exibir a presença nos perfis.
ALTER TABLE users ADD COLUMN last_seen_at TEXT;
CREATE INDEX IF NOT EXISTS users_last_seen_idx ON users(last_seen_at);
