-- Aviso na folha de indicação do versículo: o usuário adicionado como destinatário já foi notificado (a API envia
-- o e-mail ao incluir, POST /v1/versiculo-indicacao-usuario).
-- Idempotente: só insere chaves inexistentes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('usuarioIndicadoNotificado',
   'Usuário adicionado e notificado da indicação',
   'Usuario agregado y notificado de la recomendación',
   'User added and notified of the recommendation')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
