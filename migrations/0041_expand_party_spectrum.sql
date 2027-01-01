-- Campo sem CHECK restritivo para aceitar todas as faixas do espectro político.
-- Preserva os valores antigos e copia os dados já cadastrados.
ALTER TABLE parties ADD COLUMN spectrum_override_full TEXT;
UPDATE parties SET spectrum_override_full = spectrum_override;

-- Aplicada pelo workflow dedicado do Cloudflare D1.
