-- Versiona as sessões para permitir revogação imediata de todos os dispositivos.
ALTER TABLE users ADD COLUMN session_version INTEGER NOT NULL DEFAULT 0;

-- Controles persistentes de tentativas de login por IP e identificador de conta.
CREATE TABLE auth_rate_limits (
  key_hash TEXT PRIMARY KEY,
  attempts INTEGER NOT NULL DEFAULT 0,
  window_started_at INTEGER NOT NULL,
  blocked_until INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX idx_auth_rate_limits_blocked_until ON auth_rate_limits(blocked_until);
