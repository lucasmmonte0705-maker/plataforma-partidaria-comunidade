-- Estado de leitura individual para notificações de mensagens pessoais e partidárias.
CREATE TABLE IF NOT EXISTS user_notification_reads (
 user_id TEXT NOT NULL,
 scope TEXT NOT NULL CHECK(scope IN ('direct','party')),
 scope_id TEXT NOT NULL,
 last_read_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
 PRIMARY KEY(user_id,scope,scope_id),
 FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS user_notification_reads_lookup_idx ON user_notification_reads(user_id,scope);
-- Evita transformar mensagens antigas em notificações novas na primeira instalação.
INSERT OR IGNORE INTO user_notification_reads(user_id,scope,scope_id,last_read_at)
 SELECT cm.user_id,'direct',cm.conversation_id,CURRENT_TIMESTAMP FROM conversation_members cm;
INSERT OR IGNORE INTO user_notification_reads(user_id,scope,scope_id,last_read_at)
 SELECT pm.user_id,'party',pm.party_id,CURRENT_TIMESTAMP FROM party_memberships pm WHERE pm.status='active';
