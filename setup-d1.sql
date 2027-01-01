-- Execute este arquivo uma única vez no console SQL do D1 recém-criado.
-- Não execute novamente sobre um banco já inicializado.

PRAGMA foreign_keys = ON;
CREATE TABLE IF NOT EXISTS users (
 id TEXT PRIMARY KEY, google_sub TEXT NOT NULL UNIQUE, email TEXT NOT NULL,
 display_name TEXT NOT NULL, uf TEXT NOT NULL, ideology TEXT, avatar_url TEXT,
 youtube_channel TEXT NOT NULL, verification_code TEXT NOT NULL UNIQUE,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('profile_incomplete','pending','approved','rejected','suspended')),
 is_admin INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 reviewed_at TEXT, reviewed_by TEXT, rejection_reason TEXT
);
CREATE TABLE IF NOT EXISTS parties (
 id TEXT PRIMARY KEY, name TEXT NOT NULL, acronym TEXT NOT NULL UNIQUE,
 description TEXT DEFAULT '', logo_url TEXT, created_by TEXT NOT NULL,
 president_user_id TEXT, status TEXT NOT NULL DEFAULT 'active', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(created_by) REFERENCES users(id), FOREIGN KEY(president_user_id) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS party_memberships (
 id TEXT PRIMARY KEY, party_id TEXT NOT NULL, user_id TEXT NOT NULL,
 role TEXT NOT NULL DEFAULT 'member', status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','rejected','ended')),
 requested_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, decided_at TEXT, decided_by TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id), FOREIGN KEY(user_id) REFERENCES users(id),
 UNIQUE(party_id,user_id)
);
CREATE UNIQUE INDEX IF NOT EXISTS one_active_party_per_user ON party_memberships(user_id) WHERE status='active';
CREATE TABLE IF NOT EXISTS elections (
 id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT DEFAULT '', election_type TEXT NOT NULL CHECK(election_type IN ('general','internal')),
 party_id TEXT, starts_at TEXT NOT NULL, ends_at TEXT NOT NULL, candidacy_deadline TEXT NOT NULL,
 rules_json TEXT NOT NULL DEFAULT '{}', status TEXT NOT NULL DEFAULT 'draft' CHECK(status IN ('draft','scheduled','candidacies','voting','closed','cancelled')),
 created_by TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(party_id) REFERENCES parties(id), FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS candidacies (
 id TEXT PRIMARY KEY, election_id TEXT NOT NULL, user_id TEXT NOT NULL, party_id TEXT,
 statement TEXT DEFAULT '', status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
 submitted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, decided_at TEXT,
 FOREIGN KEY(election_id) REFERENCES elections(id), FOREIGN KEY(user_id) REFERENCES users(id), FOREIGN KEY(party_id) REFERENCES parties(id),
 UNIQUE(election_id,user_id)
);
CREATE TABLE IF NOT EXISTS votes (
 id TEXT PRIMARY KEY, election_id TEXT NOT NULL, voter_user_id TEXT NOT NULL, candidacy_id TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id), FOREIGN KEY(voter_user_id) REFERENCES users(id), FOREIGN KEY(candidacy_id) REFERENCES candidacies(id),
 UNIQUE(election_id,voter_user_id)
);
CREATE TABLE IF NOT EXISTS audit_log (
 id TEXT PRIMARY KEY, actor_user_id TEXT, action TEXT NOT NULL, target_type TEXT, target_id TEXT,
 details_json TEXT DEFAULT '{}', created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(actor_user_id) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS users_status_idx ON users(status);
CREATE INDEX IF NOT EXISTS memberships_user_idx ON party_memberships(user_id,status);
CREATE INDEX IF NOT EXISTS elections_status_idx ON elections(status,starts_at);


ALTER TABLE users ADD COLUMN role TEXT NOT NULL DEFAULT 'member' CHECK(role IN ('owner','admin','moderator','member'));
UPDATE users SET role='admin' WHERE is_admin=1;
CREATE INDEX IF NOT EXISTS users_role_idx ON users(role);


ALTER TABLE parties ADD COLUMN is_official INTEGER NOT NULL DEFAULT 0;
ALTER TABLE parties ADD COLUMN official_number TEXT;
ALTER TABLE parties ADD COLUMN color_hex TEXT;
CREATE TABLE IF NOT EXISTS posts (
 id TEXT PRIMARY KEY, user_id TEXT NOT NULL, content TEXT NOT NULL CHECK(length(content)<=3000),
 status TEXT NOT NULL DEFAULT 'published' CHECK(status IN ('published','hidden','deleted')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS post_likes (
 id TEXT PRIMARY KEY, post_id TEXT NOT NULL, user_id TEXT NOT NULL, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(post_id) REFERENCES posts(id) ON DELETE CASCADE, FOREIGN KEY(user_id) REFERENCES users(id), UNIQUE(post_id,user_id)
);
CREATE TABLE IF NOT EXISTS post_comments (
 id TEXT PRIMARY KEY, post_id TEXT NOT NULL, user_id TEXT NOT NULL, content TEXT NOT NULL CHECK(length(content)<=1000), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(post_id) REFERENCES posts(id) ON DELETE CASCADE, FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS conversations (
 id TEXT PRIMARY KEY, pair_key TEXT NOT NULL UNIQUE, created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE IF NOT EXISTS conversation_members (
 conversation_id TEXT NOT NULL, user_id TEXT NOT NULL, PRIMARY KEY(conversation_id,user_id),
 FOREIGN KEY(conversation_id) REFERENCES conversations(id) ON DELETE CASCADE, FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS messages (
 id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, sender_id TEXT NOT NULL, content TEXT NOT NULL CHECK(length(content)<=2000),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(conversation_id) REFERENCES conversations(id) ON DELETE CASCADE, FOREIGN KEY(sender_id) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS posts_created_idx ON posts(status,created_at);
CREATE INDEX IF NOT EXISTS comments_post_idx ON post_comments(post_id,created_at);
CREATE INDEX IF NOT EXISTS messages_conversation_idx ON messages(conversation_id,created_at);

ALTER TABLE users ADD COLUMN password_hash TEXT;
ALTER TABLE users ADD COLUMN password_salt TEXT;
ALTER TABLE users ADD COLUMN failed_logins INTEGER NOT NULL DEFAULT 0;
ALTER TABLE users ADD COLUMN locked_until INTEGER NOT NULL DEFAULT 0;

CREATE TABLE IF NOT EXISTS membership_history (
 id INTEGER PRIMARY KEY AUTOINCREMENT, user_id TEXT NOT NULL, party_id TEXT NOT NULL,
 joined_at TEXT NOT NULL, left_at TEXT
);
CREATE INDEX IF NOT EXISTS history_user_idx ON membership_history(user_id,joined_at);
CREATE TRIGGER IF NOT EXISTS membership_insert_history AFTER INSERT ON party_memberships WHEN NEW.status='active'
BEGIN INSERT INTO membership_history(user_id,party_id,joined_at) VALUES(NEW.user_id,NEW.party_id,strftime('%Y-%m-%dT%H:%M:%SZ','now')); END;
CREATE TRIGGER IF NOT EXISTS membership_join_history AFTER UPDATE OF status ON party_memberships WHEN NEW.status='active' AND OLD.status<>'active'
BEGIN INSERT INTO membership_history(user_id,party_id,joined_at) VALUES(NEW.user_id,NEW.party_id,strftime('%Y-%m-%dT%H:%M:%SZ','now')); END;
CREATE TRIGGER IF NOT EXISTS membership_leave_history AFTER UPDATE OF status ON party_memberships WHEN OLD.status='active' AND NEW.status<>'active'
BEGIN UPDATE membership_history SET left_at=strftime('%Y-%m-%dT%H:%M:%SZ','now') WHERE user_id=OLD.user_id AND party_id=OLD.party_id AND left_at IS NULL; END;

ALTER TABLE users ADD COLUMN pending_changes TEXT;
ALTER TABLE elections ADD COLUMN results_at TEXT;
ALTER TABLE elections ADD COLUMN reveal_minutes INTEGER NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS polls (
 id TEXT PRIMARY KEY, election_id TEXT NOT NULL, institute TEXT NOT NULL, publish_at TEXT NOT NULL,
 results TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL,
 FOREIGN KEY(election_id) REFERENCES elections(id), FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS polls_election_idx ON polls(election_id,publish_at);

-- Migração 0007 incorporada para instalações novas.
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


-- Migração 0008 incorporada para instalações novas.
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


-- Migração 0009 incorporada para instalações novas.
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


-- Migração 0010 incorporada para instalações novas.
ALTER TABLE posts ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS candidacy_supports (id TEXT PRIMARY KEY,candidacy_id TEXT NOT NULL,user_id TEXT NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,UNIQUE(candidacy_id,user_id));
CREATE INDEX IF NOT EXISTS candidacy_supports_idx ON candidacy_supports(candidacy_id);
CREATE TABLE IF NOT EXISTS community_polls (id TEXT PRIMARY KEY,question TEXT NOT NULL,options_json TEXT NOT NULL,created_by TEXT NOT NULL,ends_at TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(created_by) REFERENCES users(id));
CREATE TABLE IF NOT EXISTS community_poll_votes (id TEXT PRIMARY KEY,poll_id TEXT NOT NULL,user_id TEXT NOT NULL,option_index INTEGER NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(poll_id) REFERENCES community_polls(id) ON DELETE CASCADE,FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,UNIQUE(poll_id,user_id));
CREATE INDEX IF NOT EXISTS community_poll_votes_poll_idx ON community_poll_votes(poll_id);

-- Migração 0011 incorporada para instalações novas.
CREATE TABLE IF NOT EXISTS election_ballots (id TEXT PRIMARY KEY,election_id TEXT NOT NULL,voter_user_id TEXT,anonymous_token_hash TEXT,voter_uf TEXT,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,FOREIGN KEY(voter_user_id) REFERENCES users(id) ON DELETE SET NULL);
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_user_once ON election_ballots(election_id,voter_user_id) WHERE voter_user_id IS NOT NULL;
CREATE UNIQUE INDEX IF NOT EXISTS election_ballots_anon_once ON election_ballots(election_id,anonymous_token_hash) WHERE anonymous_token_hash IS NOT NULL;
CREATE INDEX IF NOT EXISTS election_ballots_election_idx ON election_ballots(election_id,created_at);
CREATE TABLE IF NOT EXISTS election_ballot_choices (id TEXT PRIMARY KEY,ballot_id TEXT NOT NULL,candidacy_id TEXT NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(ballot_id) REFERENCES election_ballots(id) ON DELETE CASCADE,FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,UNIQUE(ballot_id,candidacy_id));
CREATE INDEX IF NOT EXISTS election_ballot_choices_ballot_idx ON election_ballot_choices(ballot_id);
CREATE INDEX IF NOT EXISTS election_ballot_choices_candidate_idx ON election_ballot_choices(candidacy_id);


-- Migração 0012 incorporada para instalações novas.
CREATE TABLE IF NOT EXISTS election_ballot_party_choices (id TEXT PRIMARY KEY,ballot_id TEXT NOT NULL,party_id TEXT NOT NULL,created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,FOREIGN KEY(ballot_id) REFERENCES election_ballots(id) ON DELETE CASCADE,FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,UNIQUE(ballot_id,party_id));
CREATE INDEX IF NOT EXISTS election_ballot_party_choices_ballot_idx ON election_ballot_party_choices(ballot_id);
CREATE INDEX IF NOT EXISTS election_ballot_party_choices_party_idx ON election_ballot_party_choices(party_id);


-- Migração 0013 incorporada para instalações novas.
CREATE TABLE IF NOT EXISTS party_requests (
 id TEXT PRIMARY KEY,
 user_id TEXT NOT NULL,
 name TEXT NOT NULL,
 acronym TEXT NOT NULL,
 description TEXT NOT NULL DEFAULT '',
 logo_url TEXT,
 color_hex TEXT,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','approved','rejected')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 decided_by TEXT,
 created_party_id TEXT,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(decided_by) REFERENCES users(id),
 FOREIGN KEY(created_party_id) REFERENCES parties(id)
);
CREATE INDEX IF NOT EXISTS party_requests_status_created_idx ON party_requests(status,created_at);
CREATE INDEX IF NOT EXISTS party_requests_user_status_idx ON party_requests(user_id,status);


-- Migração 0014 incorporada para instalações novas.
-- Biblioteca histórica de partidos e cargos públicos/roleplay.
ALTER TABLE parties ADD COLUMN dissolved_at TEXT;
ALTER TABLE parties ADD COLUMN dissolution_reason TEXT;
ALTER TABLE parties ADD COLUMN automatic_origin INTEGER NOT NULL DEFAULT 0;
UPDATE parties SET automatic_origin=1 WHERE id LIKE 'official-%';

ALTER TABLE elections ADD COLUMN is_main_for_party_history INTEGER NOT NULL DEFAULT 0;
ALTER TABLE elections ADD COLUMN role_title TEXT;
ALTER TABLE elections ADD COLUMN role_type TEXT;
ALTER TABLE elections ADD COLUMN role_minor INTEGER NOT NULL DEFAULT 0;
ALTER TABLE elections ADD COLUMN role_limit INTEGER;

CREATE TABLE IF NOT EXISTS party_election_wins (
 id TEXT PRIMARY KEY,
 election_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 candidacy_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id),
 FOREIGN KEY(candidacy_id) REFERENCES candidacies(id),
 FOREIGN KEY(user_id) REFERENCES users(id),
 UNIQUE(election_id,candidacy_id)
);
CREATE INDEX IF NOT EXISTS party_election_wins_party_idx ON party_election_wins(party_id,election_id);

CREATE TABLE IF NOT EXISTS profile_role_history (
 id TEXT PRIMARY KEY,
 user_id TEXT NOT NULL,
 election_id TEXT,
 role_title TEXT NOT NULL,
 role_type TEXT NOT NULL CHECK(role_type IN ('roleplay','moderation')),
 is_minor INTEGER NOT NULL DEFAULT 0,
 source TEXT NOT NULL DEFAULT 'election',
 started_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 ended_at TEXT,
 end_reason TEXT,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE SET NULL
);
CREATE INDEX IF NOT EXISTS profile_role_history_user_idx ON profile_role_history(user_id,started_at);
CREATE INDEX IF NOT EXISTS profile_role_history_active_idx ON profile_role_history(role_title,role_type,ended_at);
CREATE UNIQUE INDEX IF NOT EXISTS profile_role_history_election_role_unique ON profile_role_history(election_id,user_id,role_title,role_type) WHERE election_id IS NOT NULL;

INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source,started_at)
SELECT 'staff-initial-'||id,id,
 CASE role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff',created_at
FROM users WHERE role IN ('owner','admin','moderator');

CREATE TRIGGER IF NOT EXISTS users_staff_role_history
AFTER UPDATE OF role ON users
WHEN OLD.role IS NOT NEW.role
BEGIN
 UPDATE profile_role_history SET ended_at=CURRENT_TIMESTAMP,end_reason='Alteração administrativa'
 WHERE user_id=OLD.id AND source='staff' AND ended_at IS NULL;
 INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source)
 SELECT 'staff-'||lower(hex(randomblob(16))),NEW.id,
 CASE NEW.role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff'
 WHERE NEW.role IN ('owner','admin','moderator');
END;


-- Migração 0015 incorporada para instalações novas.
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


-- Migração 0016 incorporada para instalações novas.
-- Última atividade pública para exibir a presença nos perfis.
ALTER TABLE users ADD COLUMN last_seen_at TEXT;
CREATE INDEX IF NOT EXISTS users_last_seen_idx ON users(last_seen_at);


-- Migração 0017 incorporada para instalações novas.
-- Permite que eleições atribuam separadamente cargos de administrador e moderador.
-- Mantém os registros antigos de roleplay/moderação e o histórico já existente.
DROP TRIGGER IF EXISTS users_staff_role_history;

CREATE TABLE profile_role_history_new (
 id TEXT PRIMARY KEY,
 user_id TEXT NOT NULL,
 election_id TEXT,
 role_title TEXT NOT NULL,
 role_type TEXT NOT NULL CHECK(role_type IN ('roleplay','moderation','moderator','administrator')),
 is_minor INTEGER NOT NULL DEFAULT 0,
 source TEXT NOT NULL DEFAULT 'election',
 started_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 ended_at TEXT,
 end_reason TEXT,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE SET NULL
);
INSERT INTO profile_role_history_new(id,user_id,election_id,role_title,role_type,is_minor,source,started_at,ended_at,end_reason)
SELECT id,user_id,election_id,role_title,role_type,is_minor,source,started_at,ended_at,end_reason
FROM profile_role_history;
DROP TABLE profile_role_history;
ALTER TABLE profile_role_history_new RENAME TO profile_role_history;
CREATE INDEX IF NOT EXISTS profile_role_history_user_idx ON profile_role_history(user_id,started_at);
CREATE INDEX IF NOT EXISTS profile_role_history_active_idx ON profile_role_history(role_title,role_type,ended_at);
CREATE UNIQUE INDEX IF NOT EXISTS profile_role_history_election_role_unique ON profile_role_history(election_id,user_id,role_title,role_type) WHERE election_id IS NOT NULL;

-- Evita duplicar no histórico o cargo que já foi registrado pela eleição.
CREATE TRIGGER users_staff_role_history
AFTER UPDATE OF role ON users
WHEN OLD.role IS NOT NEW.role
BEGIN
 UPDATE profile_role_history SET ended_at=CURRENT_TIMESTAMP,end_reason='Alteração administrativa'
 WHERE user_id=OLD.id AND source='staff' AND ended_at IS NULL;
 INSERT INTO profile_role_history(id,user_id,role_title,role_type,is_minor,source)
 SELECT 'staff-'||lower(hex(randomblob(16))),NEW.id,
 CASE NEW.role WHEN 'owner' THEN 'Proprietário' WHEN 'admin' THEN 'Administrador' WHEN 'moderator' THEN 'Moderador' END,
 'moderation',0,'staff'
 WHERE NEW.role IN ('owner','admin','moderator')
 AND NOT EXISTS(
  SELECT 1 FROM profile_role_history
  WHERE user_id=NEW.id AND ended_at IS NULL
  AND ((NEW.role='admin' AND role_type='administrator')
    OR (NEW.role='moderator' AND role_type='moderator'))
 );


-- Migração 0018 incorporada para instalações novas.
-- Versiona as sessões para permitir revogação imediata de todos os dispositivos.
ALTER TABLE users ADD COLUMN session_version INTEGER NOT NULL DEFAULT 0;

-- Controles persistentes de tentativas de login por IP e identificador de conta.
CREATE TABLE auth_rate_limits (
  key_hash TEXT PRIMARY KEY,
  attempts INTEGER NOT NULL DEFAULT 0,
  window_started_at INTEGER NOT NULL,
  blocked_until INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX idx_auth_rate_limits_blocked_until ON auth_rate_limits(blocked_until);


-- Migração 0019 incorporada para instalações novas.
-- Preferência de privacidade da presença pública.
-- Padrão 1: mantém a funcionalidade ativa para todos os perfis existentes.
ALTER TABLE users ADD COLUMN last_seen_public INTEGER NOT NULL DEFAULT 1 CHECK (last_seen_public IN (0,1));


-- Migração 0020 incorporada para instalações novas.
-- Mensagens oficiais e votações ponderadas da equipe.
CREATE TABLE IF NOT EXISTS system_messages (
 id TEXT PRIMARY KEY,
 recipient_user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 sender_user_id TEXT REFERENCES users(id) ON DELETE SET NULL,
 sender_role TEXT NOT NULL,
 sender_label TEXT NOT NULL,
 subject TEXT NOT NULL,
 content TEXT NOT NULL,
 message_type TEXT NOT NULL DEFAULT 'announcement',
 metadata_json TEXT,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 read_at TEXT
);
CREATE INDEX IF NOT EXISTS idx_system_messages_recipient_created ON system_messages(recipient_user_id,created_at DESC);
CREATE TABLE IF NOT EXISTS staff_motions (
 id TEXT PRIMARY KEY,
 motion_type TEXT NOT NULL CHECK(motion_type IN ('delete_user','impugn_candidacy')),
 target_user_id TEXT REFERENCES users(id) ON DELETE SET NULL,
 candidacy_id TEXT REFERENCES candidacies(id) ON DELETE SET NULL,
 election_id TEXT REFERENCES elections(id) ON DELETE SET NULL,
 reason TEXT NOT NULL,
 created_by TEXT NOT NULL REFERENCES users(id),
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','awaiting_owner','approved','rejected','vetoed','cancelled')),
 deadline TEXT NOT NULL,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 result_json TEXT
);
CREATE INDEX IF NOT EXISTS idx_staff_motions_status_deadline ON staff_motions(status,deadline);
CREATE TABLE IF NOT EXISTS staff_motion_voters (
 id TEXT PRIMARY KEY,
 motion_id TEXT NOT NULL REFERENCES staff_motions(id) ON DELETE CASCADE,
 voter_user_id TEXT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 voter_role TEXT NOT NULL CHECK(voter_role IN ('admin','moderator')),
 weight REAL NOT NULL CHECK(weight IN (1.0,0.3)),
 vote TEXT CHECK(vote IN ('yes','no')),
 voted_at TEXT,
 UNIQUE(motion_id,voter_user_id)
);
CREATE INDEX IF NOT EXISTS idx_staff_motion_voters_motion ON staff_motion_voters(motion_id);
CREATE TABLE IF NOT EXISTS staff_message_permissions (
 user_id TEXT PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
 enabled INTEGER NOT NULL DEFAULT 0 CHECK(enabled IN (0,1)),
 granted_by TEXT NOT NULL REFERENCES users(id),
 updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);


-- Migração 0021 incorporada para instalações novas.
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


-- Migração 0022 incorporada para instalações novas.
ALTER TABLE election_ballots ADD COLUMN blank_votes INTEGER NOT NULL DEFAULT 0;
ALTER TABLE election_ballots ADD COLUMN null_votes INTEGER NOT NULL DEFAULT 0;



-- Migração 0023 incorporada para instalações novas.
-- Votações internas para confirmar ou retirar candidaturas.
CREATE TABLE IF NOT EXISTS party_candidacy_decisions (
 id TEXT PRIMARY KEY,
 candidacy_id TEXT NOT NULL,
 party_id TEXT NOT NULL,
 election_id TEXT NOT NULL,
 action TEXT NOT NULL CHECK(action IN ('approve','remove')),
 created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 decided_at TEXT,
 FOREIGN KEY(candidacy_id) REFERENCES candidacies(id) ON DELETE CASCADE,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(election_id) REFERENCES elections(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_candidacy_decisions_party_idx ON party_candidacy_decisions(party_id,status,created_at);
CREATE UNIQUE INDEX IF NOT EXISTS party_candidacy_decisions_open_candidate_idx ON party_candidacy_decisions(candidacy_id) WHERE status='open';
CREATE TABLE IF NOT EXISTS party_candidacy_decision_votes (
 id TEXT PRIMARY KEY,
 decision_id TEXT NOT NULL,
 user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_candidacy_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE,
 UNIQUE(decision_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_candidacy_decision_votes_idx ON party_candidacy_decision_votes(decision_id,vote);
-- Candidaturas pendentes antigas também passam a ter uma votação.
UPDATE candidacies SET status='approved',decided_at=CURRENT_TIMESTAMP
WHERE status='pending' AND party_id IN (SELECT party_id FROM party_memberships WHERE status='active' GROUP BY party_id HAVING COUNT(*)<=1);
INSERT INTO party_candidacy_decisions(id,candidacy_id,party_id,election_id,action,created_by)
SELECT lower(hex(randomblob(16))),c.id,c.party_id,c.election_id,'approve',c.user_id
FROM candidacies c
WHERE c.status='pending' AND c.party_id IS NOT NULL
AND EXISTS(SELECT 1 FROM party_memberships pm WHERE pm.party_id=c.party_id AND pm.status='active' GROUP BY pm.party_id HAVING COUNT(*)>1)
AND NOT EXISTS(SELECT 1 FROM party_candidacy_decisions d WHERE d.candidacy_id=c.id AND d.status='open');

-- Votações internas para solicitar a expulsão de filiados.
-- Votações internas para solicitar a expulsão de filiados.
CREATE TABLE IF NOT EXISTS party_expulsion_decisions (
 id TEXT PRIMARY KEY, party_id TEXT NOT NULL, target_user_id TEXT NOT NULL, reason TEXT NOT NULL, created_by TEXT NOT NULL,
 status TEXT NOT NULL DEFAULT 'open' CHECK(status IN ('open','approved','rejected','cancelled')),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, decided_at TEXT,
 FOREIGN KEY(party_id) REFERENCES parties(id) ON DELETE CASCADE,
 FOREIGN KEY(target_user_id) REFERENCES users(id) ON DELETE CASCADE,
 FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS party_expulsion_decisions_party_idx ON party_expulsion_decisions(party_id,status,created_at);
CREATE UNIQUE INDEX IF NOT EXISTS party_expulsion_decisions_open_target_idx ON party_expulsion_decisions(party_id,target_user_id) WHERE status='open';
CREATE TABLE IF NOT EXISTS party_expulsion_decision_votes (
 id TEXT PRIMARY KEY, decision_id TEXT NOT NULL, user_id TEXT NOT NULL,
 vote TEXT NOT NULL CHECK(vote IN ('yes','no')), created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY(decision_id) REFERENCES party_expulsion_decisions(id) ON DELETE CASCADE,
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE, UNIQUE(decision_id,user_id)
);
CREATE INDEX IF NOT EXISTS party_expulsion_decision_votes_idx ON party_expulsion_decision_votes(decision_id,vote);
