-- Apresentação do app (rota /apresentacao): telas das novidades — anotações e marca-texto salvos na conta (com a tela
-- "Minhas anotações"), busca na Bíblia e lembrete diário de leitura — e o texto revisto de "Compartilhe a Palavra"
-- (agora também compartilha versículos).
-- Rodar depois de traducao_apresentacao.sql e traducao_apresentacao_funcionalidades.sql. Idempotente: insere só as
-- chaves inexistentes e reescreve o texto revisto.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('apresentacaoAnotacoes', 'Destaque e anote', 'Destaque y anote', 'Highlight and take notes'),
  ('apresentacaoAnotacoesTexto', 'Pinte trechos com o marca-texto, escreva anotações e organize tudo com tags. Em "Minhas anotações" você encontra todas, e elas ficam salvas na sua conta.', 'Resalte fragmentos con el marcador, escriba notas y organícelo todo con etiquetas. En "Mis anotaciones" las encuentra todas, y quedan guardadas en su cuenta.', 'Highlight passages, write notes and organize everything with tags. "My notes" shows them all, and they are saved to your account.'),
  ('apresentacaoBusca', 'Busque na Bíblia', 'Busque en la Biblia', 'Search the Bible'),
  ('apresentacaoBuscaTexto', 'Lembra só de uma palavra? Busque na versão que você lê, sem se preocupar com acentos, e abra o versículo direto na leitura.', '¿Solo recuerda una palabra? Busque en la versión que lee, sin preocuparse por los acentos, y abra el versículo directamente en la lectura.', 'Only remember one word? Search the version you read, accents don''t matter, and open the verse right in the reader.'),
  ('apresentacaoLembrete', 'Um lembrete por dia', 'Un recordatorio al día', 'A daily reminder'),
  ('apresentacaoLembreteTexto', 'Escolha um horário e receba todo dia um lembrete para separar alguns minutos para a Palavra.', 'Elija una hora y reciba cada día un recordatorio para dedicar unos minutos a la Palabra.', 'Pick a time and get a daily reminder to set aside a few minutes for the Word.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Texto revisto: "Compartilhe a Palavra" inclui o compartilhamento de versículos.
UPDATE public.traducao t
SET trad_pt_br = v.trad_pt_br, trad_es_es = v.trad_es_es, trad_en_us = v.trad_en_us, updated_at = now()
FROM (VALUES
  ('apresentacaoCompartilheTexto', 'Indique versículos a outras pessoas com um comentário, envie trechos e versículos pelo WhatsApp ou e-mail e conheça os versículos marcantes de pessoas renomadas.', 'Recomiende versículos a otras personas con un comentario, envíe fragmentos y versículos por WhatsApp o correo y conozca los versículos destacados de personas reconocidas.', 'Recommend verses to other people with a comment, send passages and verses via WhatsApp or email and discover the meaningful verses of well-known people.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE t.trad_chave = v.trad_chave;
