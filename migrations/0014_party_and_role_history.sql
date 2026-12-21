-- Biblioteca histórica de partidos e cargos públicos/roleplay.
ALTER TABLE parties ADD COLUMN dissolved_at TEXT;
ALTER TABLE parties ADD COLUMN dissolution_reason TEXT;
ALTER TABLE parties ADD COLUMN automatic_origin INTEGER NOT NULL DEFAULT 0;
UPDATE parties SET automatic_origin=1 WHERE id LIKE 'official-%';

ALTER TABLE elections ADD COLUMN is_main_for_party_history INTEGER NOT NULL DEFAULT 0;
ALTER TABLE elections ADD COLUMN role_title TEXT;
ALTER TABLE elections ADD COLUMN role_type TEXT;
ALTER TABLE elections ADD COLUMN role_minor INTEGER NOT NULL DEFAULT 0;
ALTER TABLE elections ADD COLUMN role_limit INTEGER;

CREATE TABLE IF NOT EXISTS party_election_wins (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 candidacy_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id),
 FOREIGN KEY(candidacy_id) REFERENCES candidacies(id),
 FOREIGN KEY(user_id) REFERENCES users(id),
 UNIQUE(election_id,candidacy_id)
);
CREATE INDEX IF NOT EXISTS party_election_wins_party_idx ON party_election_wins(party_id,election_id);

CREATE TABLE IF NOT EXISTS profile_role_history (
 id TEXT PRIMARY KEY,
 user_id TEXT NOT NULL,
 election_id TEXT,
 role_title TEXT NOT NULL,
 role_type TEXT NOT NULL CHECK(role_type IN ('roleplay','moderation')),
 is_minor INTEGER NOT NULL DEFAULT 0,
 source TEXT NOT NULL DEFAULT 'election',
 started_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 ended_at TEXT,
 end_reason TEXT,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS profile_role_history_user_idx ON profile_role_history(user_id,started_at);
CREATE INDEX IF NOT EXISTS profile_role_history_active_idx ON profile_role_history(role_title,role_type,ended_at);
CREATE UNIQUE INDEX IF NOT EXISTS profile_role_history_election_role_unique ON profile_role_history(election_id,user_id,role_title,role_type) WHERE election_id IS NOT NULL;

INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source,started_at)
SELECT 'staff-initial-'||id,id,
 CASE role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff',created_at
FROM users WHERE role IN ('owner','admin','moderator');

CREATE TRIGGER IF NOT EXISTS users_staff_role_history
AFTER UPDATE OF role ON users
WHEN OLD.role IS NOT NEW.role
BEGIN
 UPDATE profile_role_history SET ended_at=CURRENT_TIMESTAMP,end_reason='Alteração administrativa'
 WHERE user_id=OLD.id AND source='staff' AND ended_at IS NULL;
 INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source)
 SELECT 'staff-'||lower(hex(randomblob(16))),NEW.id,
 CASE NEW.role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff'
 WHERE NEW.role IN ('owner','admin','moderator');
END;
