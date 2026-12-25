-- 0031: segundo turno dentro da mesma eleição, com cédulas e eleitorado separados por turno.
ALTER TABLE elections ADD COLUMN second_round_at TEXT;
ALTER TABLE elections ADD COLUMN second_round_ends_at TEXT;
ALTER TABLE elections ADD COLUMN current_round INTEGER NOT NULL DEFAULT 1 CHECK(current_round IN (1,2));
ALTER TABLE election_ballots ADD COLUMN round_number INTEGER NOT NULL DEFAULT 1 CHECK(round_number IN (1,2));

DROP INDEX IF EXISTS election_ballots_user_once;
DROP INDEX IF EXISTS election_ballots_anon_once;
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_user_round_once ON election_ballots(election_id,round_number,voter_user_id) WHERE voter_user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_anon_round_once ON election_ballots(election_id,round_number,anonymous_token_hash) WHERE anonymous_token_hash IS NOT NULL;
CREATE INDEX IF NOT EXISTS election_ballots_round_idx ON election_ballots(election_id,round_number,created_at,id);

CREATE TABLE IF NOT EXISTS election_round_electorates (
 election_id TEXT NOT NULL,
 round_number INTEGER NOT NULL CHECK(round_number IN (1,2)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(election_id,round_number),
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS election_round_eligible_voters (
 election_id TEXT NOT NULL,
 round_number INTEGER NOT NULL CHECK(round_number IN (1,2)),
 user_id TEXT NOT NULL,
 voter_uf TEXT,
 voted_at TEXT,
 PRIMARY KEY(election_id,round_number,user_id),
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS election_round_eligible_status_idx ON election_round_eligible_voters(election_id,round_number,voted_at);
INSERT OR IGNORE INTO election_round_electorates(election_id,round_number,created_at)
 SELECT election_id,1,created_at FROM election_electorates;
INSERT OR IGNORE INTO election_round_eligible_voters(election_id,round_number,user_id,voter_uf,voted_at)
 SELECT election_id,1,user_id,voter_uf,voted_at FROM election_eligible_voters;

CREATE TABLE IF NOT EXISTS election_runoff_candidates (
 election_id TEXT NOT NULL,
 candidacy_id TEXT NOT NULL,
 rank INTEGER NOT NULL CHECK(rank IN (1,2)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(election_id,candidacy_id),
 UNIQUE(election_id,rank),
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE
);
