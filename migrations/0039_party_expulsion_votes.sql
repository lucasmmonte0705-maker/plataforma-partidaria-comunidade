-- Migração de esquema para a nova função de expulsão democrática de membros.
-- Votações internas para solicitar a expulsão de filiados.
CREATE TABLE IF NOT EXISTS party_expulsion_decisions (
 id TEXT PRIMARY KEY, party_id TEXT NOT NULL, target_user_id TEXT NOT NULL, reason TEXT NOT NULL, created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, decided_at TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(target_user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_expulsion_decisions_party_idx ON party_expulsion_decisions(party_id,status,created_at);
CREATE UNIQUE INDEX IF NOT EXISTS party_expulsion_decisions_open_target_idx ON party_expulsion_decisions(party_id,target_user_id) WHERE status='open';
CREATE TABLE IF NOT EXISTS party_expulsion_decision_votes (
 id TEXT PRIMARY KEY, decision_id TEXT NOT NULL, user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_expulsion_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE, UNIQUE(decision_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_expulsion_decision_votes_idx ON party_expulsion_decision_votes(decision_id,vote);
