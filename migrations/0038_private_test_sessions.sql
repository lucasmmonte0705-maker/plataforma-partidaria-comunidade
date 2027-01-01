-- Sessões descartáveis de perfis de teste: presença para detectar abas encerradas.
ALTER TABLE test_profile_sessions ADD COLUMN last_seen_at TEXT;
UPDATE test_profile_sessions SET last_seen_at=COALESCE(closed_at,created_at) WHERE last_seen_at IS NULL;
CREATE INDEX IF NOT EXISTS test_profile_sessions_active_seen_idx
ON test_profile_sessions(active,last_seen_at);
