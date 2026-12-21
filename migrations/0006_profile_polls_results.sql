ALTER TABLE users ADD COLUMN pending_changes TEXT;
ALTER TABLE elections ADD COLUMN results_at TEXT;
ALTER TABLE elections ADD COLUMN reveal_minutes INTEGER NOT NULL DEFAULT 0;
CREATE TABLE IF NOT EXISTS polls (
 id TEXT PRIMARY KEY, election_id TEXT NOT NULL, institute TEXT NOT NULL, publish_at TEXT NOT NULL,
 results TEXT NOT NULL DEFAULT '', created_by TEXT NOT NULL,
 FOREIGN KEY(election_id) REFERENCES elections(id), FOREIGN KEY(created_by) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS polls_election_idx ON polls(election_id,publish_at);
