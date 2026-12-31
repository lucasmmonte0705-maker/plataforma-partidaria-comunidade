-- Permite reutilizar siglas de partidos dissolvidos sem perder o nome histórico exibido na biblioteca.
ALTER TABLE parties ADD COLUMN former_acronym TEXT;

UPDATE parties
SET former_acronym=acronym,
    acronym=acronym || ' [D-' || substr(id,1,8) || ']'
WHERE status='dissolved' AND former_acronym IS NULL;

-- Aplicação remota controlada pelo fluxo aplicar-e-publicar-0037.
