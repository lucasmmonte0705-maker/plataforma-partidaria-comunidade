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
