-- Atualização 0026: categorias visuais e período dos mandatos no histórico de cargos.
ALTER TABLE profile_role_history ADD COLUMN role_category TEXT NOT NULL DEFAULT 'main' CHECK(role_category IN ('main','community','administration'));
ALTER TABLE profile_role_history ADD COLUMN mandate_start_at TEXT;
ALTER TABLE profile_role_history ADD COLUMN mandate_end_at TEXT;
UPDATE profile_role_history SET role_category='administration' WHERE role_type IN ('moderation','moderator','administrator');
CREATE INDEX IF NOT EXISTS profile_role_history_mandate_idx ON profile_role_history(role_title,role_type,role_category,mandate_start_at,mandate_end_at,ended_at);
