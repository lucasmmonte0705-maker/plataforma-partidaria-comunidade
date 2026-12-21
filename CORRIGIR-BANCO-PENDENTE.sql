-- REPARO DO BANCO D1 — ATUALIZAÇÕES 0007, 0008 E 0009
-- Este arquivo preserva os dados existentes e cria apenas as estruturas pendentes.
-- O diagnóstico atual mostrou que as três atualizações estão ausentes.
-- Execute UMA ÚNICA VEZ no banco comunidade-db. Não execute setup-d1.sql novamente.


-- ===== INÍCIO DA ATUALIZAÇÃO 0007 =====
-- Atualização 0007: eleições comunitárias, moderação e espaços privados dos partidos.
-- Execute UMA ÚNICA VEZ no D1 já existente. Não execute setup-d1.sql novamente.
ALTER TABLE users ADD COLUMN review_flag TEXT NOT NULL DEFAULT 'normal' CHECK(review_flag IN ('normal','suspect'));
ALTER TABLE users ADD COLUMN banned_until TEXT;
ALTER TABLE users ADD COLUMN ban_reason TEXT;
ALTER TABLE elections ADD COLUMN show_on_home INTEGER NOT NULL DEFAULT 1;
ALTER TABLE elections ADD COLUMN member_created INTEGER NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS anonymous_votes (
 id TEXT PRIMARY KEY, election_id TEXT NOT NULL, token_hash TEXT NOT NULL, candidacy_id TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id), FOREIGN KEY(candidacy_id) REFERENCES candidacies(id),
 UNIQUE(election_id,token_hash)
);
CREATE INDEX IF NOT EXISTS anonymous_votes_election_idx ON anonymous_votes(election_id,candidacy_id);
CREATE TABLE IF NOT EXISTS party_messages (
 id TEXT PRIMARY KEY, party_id TEXT NOT NULL, user_id TEXT NOT NULL, content TEXT NOT NULL CHECK(length(content)<=2000),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE, FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_messages_party_idx ON party_messages(party_id,created_at);
-- ===== FIM DA ATUALIZAÇÃO 0007 =====

-- ===== INÍCIO DA ATUALIZAÇÃO 0008 =====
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
-- ===== FIM DA ATUALIZAÇÃO 0008 =====

-- ===== INÍCIO DA ATUALIZAÇÃO 0009 =====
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
-- ===== FIM DA ATUALIZAÇÃO 0009 =====
