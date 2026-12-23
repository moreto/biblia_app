-- Tradução da tela de login com a imagem de fundo e o formulário no bottom sheet: com a biometria ativa, o botão que
-- abre o formulário diz "Entrar com senha". Idempotente: só insere chaves inexistentes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('entrarComSenha', 'Entrar com senha', 'Entrar con contraseña', 'Sign in with password')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
