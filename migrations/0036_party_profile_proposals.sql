CREATE TABLE IF NOT EXISTS party_profile_proposals (
 id TEXT PRIMARY KEY,
 party_id TEXT NOT NULL,
 proposer_user_id TEXT NOT NULL,
 proposed_data_json TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending_owner_review','pending','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 expires_at TEXT NOT NULL,
 decided_at TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id),
 FOREIGN KEY(proposer_user_id) REFERENCES users(id)
);
CREATE UNIQUE INDEX IF NOT EXISTS party_profile_one_pending_idx
 ON party_profile_proposals(party_id) WHERE status IN ('pending_owner_review','pending');
CREATE TABLE IF NOT EXISTS party_profile_proposal_votes (
 id TEXT PRIMARY KEY,
 proposal_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(proposal_id) REFERENCES party_profile_proposals(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id),
 UNIQUE(proposal_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_profile_votes_proposal_idx
 ON party_profile_proposal_votes(proposal_id,vote);
