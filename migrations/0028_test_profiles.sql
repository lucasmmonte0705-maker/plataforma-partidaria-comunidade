-- Atualização 0028: perfis temporários de teste exclusivos de proprietário e administradores.
CREATE TABLE IF NOT EXISTS test_profile_accounts (
 owner_user_id TEXT NOT NULL,
 slot INTEGER NOT NULL CHECK(slot BETWEEN 1 AND 3),
 user_id TEXT NOT NULL UNIQUE,
 username TEXT NOT NULL UNIQUE,
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(owner_user_id,slot),
 FOREIGN KEY(owner_user_id) REFERENCES users(id),
 FOREIGN KEY(user_id) REFERENCES users(id)
);
CREATE TABLE IF NOT EXISTS test_profile_sessions (
 id TEXT PRIMARY KEY,
 owner_user_id TEXT NOT NULL,
 test_user_id TEXT NOT NULL,
 slot INTEGER NOT NULL CHECK(slot BETWEEN 1 AND 3),
 token_hash TEXT NOT NULL,
 active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1)),
 created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 closed_at TEXT,
 FOREIGN KEY(owner_user_id) REFERENCES users(id),
 FOREIGN KEY(test_user_id) REFERENCES users(id)
);
CREATE INDEX IF NOT EXISTS test_profile_sessions_owner_active_idx ON test_profile_sessions(owner_user_id,active);
CREATE INDEX IF NOT EXISTS test_profile_sessions_user_idx ON test_profile_sessions(test_user_id,active);
