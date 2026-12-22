ALTER TABLE election_ballots ADD COLUMN vote_type TEXT NOT NULL DEFAULT 'valid' CHECK(vote_type IN ('valid','null','blank'));
CREATE TABLE IF NOT EXISTS election_electorates (
 election_id TEXT PRIMARY KEY,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS election_eligible_voters (
 election_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 voter_uf TEXT,
 voted_at TEXT,
 PRIMARY KEY(election_id,user_id),
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS election_eligible_voters_status_idx ON election_eligible_voters(election_id,voted_at);
