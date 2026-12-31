CREATE TABLE IF NOT EXISTS party_description_proposals (
 id TEXT PRIMARY KEY,
 party_id TEXT NOT NULL,
 proposer_user_id TEXT NOT NULL,
 proposed_description TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 expires_at TEXT NOT NULL,
 decided_at TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id),
 FOREIGN KEY(proposer_user_id) REFERENCES users(id)
);
CREATE UNIQUE INDEX IF NOT EXISTS party_description_one_pending_idx ON party_description_proposals(party_id) WHERE status='pending';
CREATE TABLE IF NOT EXISTS party_description_proposal_votes (
 id TEXT PRIMARY KEY,
 proposal_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(proposal_id) REFERENCES party_description_proposals(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id),
 UNIQUE(proposal_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_description_votes_proposal_idx ON party_description_proposal_votes(proposal_id,vote);
-- Reforça a correção de presidências sem filiação ativa, inclusive em partidos antigos.
UPDATE parties SET president_user_id=NULL
WHERE president_user_id IS NOT NULL
AND NOT EXISTS (
 SELECT 1 FROM party_memberships m
 WHERE m.party_id=parties.id AND m.user_id=parties.president_user_id AND m.status='active'
);
