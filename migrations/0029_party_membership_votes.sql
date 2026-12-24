-- Votações para admitir novos filiados em partidos com cinco ou mais membros ativos.
CREATE TABLE IF NOT EXISTS party_membership_decisions (
 id TEXT PRIMARY KEY,
 membership_id TEXT NOT NULL UNIQUE,
 party_id TEXT NOT NULL,
 applicant_user_id TEXT NOT NULL,
 created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 FOREIGN KEY(membership_id) REFERENCES party_memberships(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(applicant_user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_membership_decisions_party_idx ON party_membership_decisions(party_id,status,created_at);
CREATE TABLE IF NOT EXISTS party_membership_decision_votes (
 id TEXT PRIMARY KEY,
 decision_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_membership_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 UNIQUE(decision_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_membership_decision_votes_idx ON party_membership_decision_votes(decision_id,vote);
