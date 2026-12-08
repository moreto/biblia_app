-- Apresentação do app (rota /apresentacao), depois de todas as funcionalidades serem ativadas: novas telas de
-- música, grupos de leitura, comunidades e dicionário, e textos revistos da leitura (com o histórico) e do "do dia"
-- (a música ganhou tela própria).
-- Rodar depois de traducao_apresentacao.sql. Idempotente: insere só as chaves inexistentes e reescreve os textos
-- revistos (conferido em GET /v1/traducao em 08/12/2026: as chaves de traducao_apresentacao.sql já estão no banco).
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('apresentacaoMusica', 'Músicas inspiradas na Bíblia', 'Canciones inspiradas en la Biblia', 'Songs inspired by the Bible'),
  ('apresentacaoMusicaTexto', 'Descubra músicas inspiradas nas Escrituras, conheça a passagem que as inspirou e ouça no Spotify, Deezer ou Apple Music.', 'Descubra canciones inspiradas en las Escrituras, conozca el pasaje que las inspiró y escúchelas en Spotify, Deezer o Apple Music.', 'Discover songs inspired by the Scriptures, learn the passage behind them and listen on Spotify, Deezer or Apple Music.'),
  ('apresentacaoGrupoLeitura', 'Leia em grupo', 'Lea en grupo', 'Read together'),
  ('apresentacaoGrupoLeituraTexto', 'Crie grupos de leitura ou participe deles, com agenda de encontros e atividades para fazer junto.', 'Cree grupos de lectura o participe en ellos, con agenda de encuentros y actividades para hacer juntos.', 'Create reading groups or join them, with a meeting schedule and activities to do together.'),
  ('apresentacaoComunidade', 'Encontre sua comunidade', 'Encuentre su comunidad', 'Find your community'),
  ('apresentacaoComunidadeTexto', 'Busque comunidades por estado e cidade, com endereços, contatos e liderança, ou cadastre a sua.', 'Busque comunidades por estado y ciudad, con direcciones, contactos y liderazgo, o registre la suya.', 'Search communities by state and city, with addresses, contacts and leadership, or register your own.'),
  ('apresentacaoDicionario', 'Dicionário sempre à mão', 'Diccionario siempre a mano', 'A dictionary at hand'),
  ('apresentacaoDicionarioTexto', 'Tire dúvidas sobre as palavras da leitura no dicionário da língua portuguesa, digitando ou falando.', 'Resuelva dudas sobre las palabras de la lectura en el diccionario de la lengua portuguesa, escribiendo o hablando.', 'Look up the words from your reading in the Portuguese dictionary, by typing or speaking.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Textos revistos: a leitura cita o histórico; o "do dia" deixa a música para a tela própria.
UPDATE public.traducao t
SET trad_pt_br = v.trad_pt_br, trad_es_es = v.trad_es_es, trad_en_us = v.trad_en_us, updated_at = now()
FROM (VALUES
  ('apresentacaoLeituraTexto', 'Escolha a versão, marque os capítulos lidos e acompanhe o progresso de cada livro, mesmo sem internet. No histórico você revê tudo o que já leu.', 'Elija la versión, marque los capítulos leídos y siga el progreso de cada libro, incluso sin internet. En el historial vuelve a ver todo lo que ya leyó.', 'Choose the version, mark the chapters you have read and follow the progress of each book, even offline. Your history shows everything you have read.'),
  ('apresentacaoDoDiaTexto', 'Uma oração e um versículo para começar o dia. Quer outro? É só sortear de novo.', 'Una oración y un versículo para empezar el día. ¿Quiere otro? Solo sortee de nuevo.', 'A prayer and a verse to start your day. Want another one? Just draw again.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE t.trad_chave = v.trad_chave;
