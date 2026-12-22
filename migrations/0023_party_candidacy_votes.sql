-- Votações internas para confirmar ou retirar candidaturas.
CREATE TABLE IF NOT EXISTS party_candidacy_decisions (
 id TEXT PRIMARY KEY,
 candidacy_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 election_id TEXT NOT NULL,
 action TEXT NOT NULL CHECK(action IN ('approve','remove')),
 created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_candidacy_decisions_party_idx ON party_candidacy_decisions(party_id,status,created_at);
CREATE UNIQUE INDEX IF NOT EXISTS party_candidacy_decisions_open_candidate_idx ON party_candidacy_decisions(candidacy_id) WHERE status='open';
CREATE TABLE IF NOT EXISTS party_candidacy_decision_votes (
 id TEXT PRIMARY KEY,
 decision_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_candidacy_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 UNIQUE(decision_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_candidacy_decision_votes_idx ON party_candidacy_decision_votes(decision_id,vote);
-- Candidaturas pendentes antigas também passam a ter uma votação.
UPDATE candidacies SET status='approved',decided_at=CURRENT_TIMESTAMP
WHERE status='pending' AND party_id IN (SELECT party_id FROM party_memberships WHERE status='active' GROUP BY party_id HAVING COUNT(*)<=1);
INSERT INTO party_candidacy_decisions(id,candidacy_id,party_id,election_id,action,created_by)
SELECT lower(hex(randomblob(16))),c.id,c.party_id,c.election_id,'approve',c.user_id
FROM candidacies c
WHERE c.status='pending' AND c.party_id IS NOT NULL
AND EXISTS(SELECT 1 FROM party_memberships pm WHERE pm.party_id=c.party_id AND pm.status='active' GROUP BY pm.party_id HAVING COUNT(*)>1)
AND NOT EXISTS(SELECT 1 FROM party_candidacy_decisions d WHERE d.candidacy_id=c.id AND d.status='open');
