-- Atualização 0008: posicionamentos oficiais dos partidos nas eleições gerais.
-- Execute depois da atualização 0007.
CREATE TABLE IF NOT EXISTS election_party_positions (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 candidate_id TEXT,
 stance TEXT NOT NULL CHECK(stance IN ('support','neutral','opposition','independent')),
 declared_by TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(candidate_id) REFERENCES candidacies(id) ON DELETE SET NULL,
 FOREIGN KEY(declared_by) REFERENCES users(id),
 UNIQUE(election_id,party_id)
);
CREATE INDEX IF NOT EXISTS election_positions_election_idx ON election_party_positions(election_id,stance,candidate_id);
CREATE INDEX IF NOT EXISTS election_positions_party_idx ON election_party_positions(party_id,updated_at);
