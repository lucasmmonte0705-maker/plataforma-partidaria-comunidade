-- Atualização 0027: vice-mandatos e pedidos de deliberação do titular.
ALTER TABLE profile_role_history ADD COLUMN is_vice INTEGER NOT NULL DEFAULT 0;
ALTER TABLE profile_role_history ADD COLUMN principal_user_id TEXT;
ALTER TABLE profile_role_history ADD COLUMN succeeded_at TEXT;
CREATE INDEX IF NOT EXISTS profile_role_history_vice_idx ON profile_role_history(principal_user_id,is_vice,ended_at);
CREATE TABLE IF NOT EXISTS mandate_action_requests (
 id TEXT PRIMARY KEY,
 role_history_id TEXT NOT NULL,
 election_id TEXT NOT NULL,
 vice_user_id TEXT NOT NULL,
 principal_user_id TEXT NOT NULL,
 title TEXT NOT NULL,
 details TEXT NOT NULL DEFAULT '',
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected','cancelled')),
 decision_note TEXT,
 decided_at TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE INDEX IF NOT EXISTS mandate_requests_principal_idx ON mandate_action_requests(principal_user_id,status,created_at);
CREATE INDEX IF NOT EXISTS mandate_requests_vice_idx ON mandate_action_requests(vice_user_id,created_at);
