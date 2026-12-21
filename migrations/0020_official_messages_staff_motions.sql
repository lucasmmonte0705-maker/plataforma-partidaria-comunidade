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
