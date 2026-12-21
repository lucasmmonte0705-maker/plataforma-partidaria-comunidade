-- Atualização 0009: pesquisas de opinião com calendário, nomes hipotéticos e pedidos da comunidade.
-- Execute UMA ÚNICA VEZ depois das atualizações 0007 e 0008.
ALTER TABLE polls ADD COLUMN title TEXT;
ALTER TABLE polls ADD COLUMN starts_at TEXT;
ALTER TABLE polls ADD COLUMN ends_at TEXT;
ALTER TABLE polls ADD COLUMN status TEXT NOT NULL DEFAULT 'scheduled';

CREATE TABLE IF NOT EXISTS opinion_poll_candidates (
 id TEXT PRIMARY KEY,
 poll_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 party_id TEXT,
 kind TEXT NOT NULL CHECK(kind IN ('official','hypothetical')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(poll_id) REFERENCES polls(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id),
 FOREIGN KEY(party_id) REFERENCES parties(id),
 UNIQUE(poll_id,user_id)
);
CREATE INDEX IF NOT EXISTS opinion_poll_candidates_poll_idx ON opinion_poll_candidates(poll_id,kind);

CREATE TABLE IF NOT EXISTS opinion_poll_votes (
 id TEXT PRIMARY KEY,
 poll_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 candidacy_user_id TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(poll_id) REFERENCES polls(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id),
 FOREIGN KEY(candidacy_user_id) REFERENCES users(id),
 UNIQUE(poll_id,user_id)
);
CREATE INDEX IF NOT EXISTS opinion_poll_votes_poll_idx ON opinion_poll_votes(poll_id,candidacy_user_id);

CREATE TABLE IF NOT EXISTS poll_requests (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 topic TEXT NOT NULL CHECK(length(topic)<=300),
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS poll_requests_user_time_idx ON poll_requests(user_id,created_at);
CREATE INDEX IF NOT EXISTS poll_requests_status_idx ON poll_requests(status,created_at);
