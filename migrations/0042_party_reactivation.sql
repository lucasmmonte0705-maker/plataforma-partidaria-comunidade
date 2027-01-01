-- Registra a reativação de partidos sem apagar a primeira dissolução.
ALTER TABLE parties ADD COLUMN revived_at TEXT;
ALTER TABLE parties ADD COLUMN revival_reason TEXT;

-- Migração aplicada pelo workflow dedicado 0042.
