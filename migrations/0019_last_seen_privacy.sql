-- Preferência de privacidade da presença pública.
-- Padrão 1: mantém a funcionalidade ativa para todos os perfis existentes.
ALTER TABLE users ADD COLUMN last_seen_public INTEGER NOT NULL DEFAULT 1 CHECK (last_seen_public IN (0,1));
