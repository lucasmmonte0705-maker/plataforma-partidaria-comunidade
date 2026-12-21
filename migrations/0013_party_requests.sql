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
