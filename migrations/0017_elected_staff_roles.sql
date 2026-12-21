-- Permite que eleições atribuam separadamente cargos de administrador e moderador.
-- Mantém os registros antigos de roleplay/moderação e o histórico já existente.
DROP TRIGGER IF EXISTS users_staff_role_history;

CREATE TABLE profile_role_history_new (
 id TEXT PRIMARY KEY,
 user_id TEXT NOT NULL,
 election_id TEXT,
 role_title TEXT NOT NULL,
 role_type TEXT NOT NULL CHECK(role_type IN ('roleplay','moderation','moderator','administrator')),
 is_minor INTEGER NOT NULL DEFAULT 0,
 source TEXT NOT NULL DEFAULT 'election',
 started_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 ended_at TEXT,
 end_reason TEXT,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE SET NULL
);
INSERT INTO profile_role_history_new(id,user_id,election_id,role_title,role_type,is_minor,source,started_at,ended_at,end_reason)
SELECT id,user_id,election_id,role_title,role_type,is_minor,source,started_at,ended_at,end_reason
FROM profile_role_history;
DROP TABLE profile_role_history;
ALTER TABLE profile_role_history_new RENAME TO profile_role_history;
CREATE INDEX IF NOT EXISTS profile_role_history_user_idx ON profile_role_history(user_id,started_at);
CREATE INDEX IF NOT EXISTS profile_role_history_active_idx ON profile_role_history(role_title,role_type,ended_at);
CREATE UNIQUE INDEX IF NOT EXISTS profile_role_history_election_role_unique ON profile_role_history(election_id,user_id,role_title,role_type) WHERE election_id IS NOT NULL;

-- Evita duplicar no histórico o cargo que já foi registrado pela eleição.
CREATE TRIGGER users_staff_role_history
AFTER UPDATE OF role ON users
WHEN OLD.role IS NOT NEW.role
BEGIN
 UPDATE profile_role_history SET ended_at=CURRENT_TIMESTAMP,end_reason='Alteração administrativa'
 WHERE user_id=OLD.id AND source='staff' AND ended_at IS NULL;
 INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source)
 SELECT 'staff-'||lower(hex(randomblob(16))),NEW.id,
 CASE NEW.role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff'
 WHERE NEW.role IN ('owner','admin','moderator')
 AND NOT EXISTS(
  SELECT 1 FROM profile_role_history
  WHERE user_id=NEW.id AND ended_at IS NULL
  AND ((NEW.role='admin' AND role_type='administrator')
    OR (NEW.role='moderator' AND role_type='moderator'))
 );
