-- Recursos de coligações, campanha, decisões partidárias e desistência de candidaturas.
ALTER TABLE party_messages ADD COLUMN message_type TEXT NOT NULL DEFAULT 'chat';
ALTER TABLE party_messages ADD COLUMN metadata_json TEXT;

CREATE TABLE IF NOT EXISTS party_decisions (
 id TEXT PRIMARY KEY,
 party_id TEXT NOT NULL,
 election_id TEXT NOT NULL,
 proposal_type TEXT NOT NULL CHECK(proposal_type IN ('support','neutral','opposition','independent')),
 candidate_id TEXT,
 created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(candidate_id) REFERENCES candidacies(id) ON DELETE SET NULL,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_decisions_party_idx ON party_decisions(party_id,status,created_at);
CREATE TABLE IF NOT EXISTS party_decision_votes (
 id TEXT PRIMARY KEY,
 decision_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 UNIQUE(decision_id,user_id)
);

CREATE TABLE IF NOT EXISTS coalitions (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 name TEXT,
 created_by TEXT NOT NULL,
 candidate_user_id TEXT NOT NULL,
 candidate_party_id TEXT NOT NULL,
 vice_user_id TEXT,
 vice_party_id TEXT,
 vice_accepted_at TEXT,
 vice_party_accepted_at TEXT,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','cancelled','rejected')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id),
 FOREIGN KEY(candidate_user_id) REFERENCES users(id),
 FOREIGN KEY(candidate_party_id) REFERENCES parties(id),
 FOREIGN KEY(vice_user_id) REFERENCES users(id),
 FOREIGN KEY(vice_party_id) REFERENCES parties(id)
);
CREATE UNIQUE INDEX IF NOT EXISTS coalitions_candidate_election_unique ON coalitions(election_id,candidate_user_id);
CREATE TABLE IF NOT EXISTS coalition_parties (
 id TEXT PRIMARY KEY,
 coalition_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'invited' CHECK(status IN ('invited','accepted','rejected')),
 invited_by TEXT NOT NULL,
 decided_by TEXT,
 decided_at TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(coalition_id) REFERENCES coalitions(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id),
 FOREIGN KEY(invited_by) REFERENCES users(id),
 FOREIGN KEY(decided_by) REFERENCES users(id),
 UNIQUE(coalition_id,party_id)
);
CREATE TABLE IF NOT EXISTS coalition_messages (
 id TEXT PRIMARY KEY,
 coalition_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 content TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(coalition_id) REFERENCES coalitions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS coalition_messages_chat_idx ON coalition_messages(coalition_id,created_at);
