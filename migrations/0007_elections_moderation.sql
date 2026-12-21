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
