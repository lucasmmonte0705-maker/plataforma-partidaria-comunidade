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
