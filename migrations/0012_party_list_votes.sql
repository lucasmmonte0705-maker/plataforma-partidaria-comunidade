CREATE TABLE IF NOT EXISTS election_ballot_party_choices (id TEXT PRIMARY KEY,ballot_id TEXT NOT NULL,party_id TEXT NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(ballot_id) REFERENCES election_ballots(id) ON DELETE CASCADE,FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,UNIQUE(ballot_id,party_id));
CREATE INDEX IF NOT EXISTS election_ballot_party_choices_ballot_idx ON election_ballot_party_choices(ballot_id);
CREATE INDEX IF NOT EXISTS election_ballot_party_choices_party_idx ON election_ballot_party_choices(party_id);
