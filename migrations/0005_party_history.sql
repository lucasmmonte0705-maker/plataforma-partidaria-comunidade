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
