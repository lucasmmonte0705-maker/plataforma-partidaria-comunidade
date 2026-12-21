-- Versiona as sessões para permitir revogação imediata de todos os dispositivos.
ALTER TABLE users ADD COLUMN session_version INTEGER NOT NULL DEFAULT 0;
