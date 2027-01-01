-- Espectro político dos partidos: definido pelo proprietário enquanto não houver filiados;
-- com filiados, calculado dinamicamente a partir do campo ideology dos perfis ativos.
ALTER TABLE parties ADD COLUMN spectrum_override TEXT CHECK(spectrum_override IS NULL OR spectrum_override IN ('Esquerda','Centro-esquerda','Centro','Centro-direita','Direita','Outro / Não classificado'));
