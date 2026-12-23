-- Atualização 0025: cédulas reais e eleitorado próprio para pesquisas de opinião.
-- Mantém as respostas antigas e as migra para o novo formato de cédula.
CREATE TABLE IF NOT EXISTS opinion_poll_electorates (
 poll_id TEXT PRIMARY KEY,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(poll_id) REFERENCES polls(id) ON DELETE CASCADE
);
CREATE TABLE IF NOT EXISTS opinion_poll_eligible_voters (
 poll_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 voter_uf TEXT,
 voted_at TEXT,
 PRIMARY KEY(poll_id,user_id),
 FOREIGN KEY(poll_id) REFERENCES polls(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS opinion_poll_eligible_status_idx ON opinion_poll_eligible_voters(poll_id,voted_at);
CREATE TABLE IF NOT EXISTS opinion_poll_ballots (
 id TEXT PRIMARY KEY,
 poll_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 choice_type TEXT NOT NULL CHECK(choice_type IN ('candidate','party','coalition','blank','null')),
 candidate_user_id TEXT,
 party_id TEXT,
 coalition_id TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(poll_id) REFERENCES polls(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(candidate_user_id) REFERENCES users(id) ON DELETE SET NULL,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE SET NULL,
 UNIQUE(poll_id,user_id)
);
CREATE INDEX IF NOT EXISTS opinion_poll_ballots_poll_choice_idx ON opinion_poll_ballots(poll_id,choice_type);
CREATE INDEX IF NOT EXISTS opinion_poll_ballots_candidate_idx ON opinion_poll_ballots(poll_id,candidate_user_id);
INSERT OR IGNORE INTO opinion_poll_ballots(id,poll_id,user_id,choice_type,candidate_user_id,created_at)
 SELECT id,poll_id,user_id,'candidate',candidacy_user_id,created_at FROM opinion_poll_votes;
