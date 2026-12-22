CREATE TABLE IF NOT EXISTS coalition_vote_transfers (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 donor_candidacy_id TEXT NOT NULL,
 recipient_candidacy_id TEXT NOT NULL,
 donor_user_id TEXT NOT NULL,
 max_votes INTEGER NOT NULL DEFAULT 0 CHECK(max_votes>=0),
 status TEXT NOT NULL DEFAULT 'active' CHECK(status IN ('active','revoked')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(donor_candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,
 FOREIGN KEY(recipient_candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,
 FOREIGN KEY(donor_user_id) REFERENCES users(id) ON DELETE CASCADE,
 UNIQUE(donor_candidacy_id,recipient_candidacy_id),
 CHECK(donor_candidacy_id<>recipient_candidacy_id)
);
CREATE INDEX IF NOT EXISTS coalition_vote_transfers_election_idx ON coalition_vote_transfers(election_id,status,created_at);
