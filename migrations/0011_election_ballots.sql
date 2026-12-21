CREATE TABLE IF NOT EXISTS election_ballots (id TEXT PRIMARY KEY,election_id TEXT NOT NULL,voter_user_id TEXT,anonymous_token_hash TEXT,voter_uf TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,FOREIGN KEY(voter_user_id) REFERENCES users(id) ON DELETE SET NULL);
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_user_once ON election_ballots(election_id,voter_user_id) WHERE voter_user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_anon_once ON election_ballots(election_id,anonymous_token_hash) WHERE anonymous_token_hash IS NOT NULL;
CREATE INDEX IF NOT EXISTS election_ballots_election_idx ON election_ballots(election_id,created_at);
CREATE TABLE IF NOT EXISTS election_ballot_choices (id TEXT PRIMARY KEY,ballot_id TEXT NOT NULL,candidacy_id TEXT NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(ballot_id) REFERENCES election_ballots(id) ON DELETE CASCADE,FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,UNIQUE(ballot_id,candidacy_id));
CREATE INDEX IF NOT EXISTS election_ballot_choices_ballot_idx ON election_ballot_choices(ballot_id);
CREATE INDEX IF NOT EXISTS election_ballot_choices_candidate_idx ON election_ballot_choices(candidacy_id);
