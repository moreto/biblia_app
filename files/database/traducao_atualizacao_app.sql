-- Tradução da faixa de versão nova na loja (Google Play), no topo do app. "atualizar", "fechar" e "reiniciar" já existem.
-- Idempotente: só insere chaves inexistentes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('atualizacaoDisponivel', 'Nova versão disponível', 'Nueva versión disponible', 'New version available'),
  ('atualizacaoBaixando', 'Baixando a nova versão...', 'Descargando la nueva versión...', 'Downloading the new version...'),
  ('atualizacaoBaixada', 'Nova versão baixada', 'Nueva versión descargada', 'New version downloaded')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
