-- Traduções da apresentação do app (rota /apresentacao): telas exibidas no primeiro acesso ao dispositivo e
-- reabertas pelo botão "Conhecer o app" da home.
-- Idempotente: só insere chaves inexistentes (conferidas em GET /v1/traducao em 08/12/2026).
-- Chave já existente reutilizada: criarConta.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('conhecerApp', 'Conhecer o app', 'Conocer la aplicación', 'About the app'),
  ('pular', 'Pular', 'Omitir', 'Skip'),
  ('proximo', 'Próximo', 'Siguiente', 'Next'),
  ('comecar', 'Começar', 'Empezar', 'Get started'),
  ('explorarApp', 'Explorar o app', 'Explorar la aplicación', 'Explore the app'),
  ('apresentacaoBoasVindas', 'Bem-vindo!', '¡Bienvenido!', 'Welcome!'),
  ('apresentacaoBoasVindasTexto', 'Seu companheiro diário para ler a Bíblia, orar e crescer na fé.', 'Su compañero diario para leer la Biblia, orar y crecer en la fe.', 'Your daily companion to read the Bible, pray and grow in faith.'),
  ('apresentacaoLeitura', 'Leia a Bíblia no seu ritmo', 'Lea la Biblia a su ritmo', 'Read the Bible at your own pace'),
  ('apresentacaoLeituraTexto', 'Escolha a versão, marque os capítulos lidos e acompanhe o progresso de cada livro, mesmo sem internet.', 'Elija la versión, marque los capítulos leídos y siga el progreso de cada libro, incluso sin internet.', 'Choose the version, mark the chapters you have read and follow the progress of each book, even offline.'),
  ('apresentacaoDoDia', 'Inspiração todos os dias', 'Inspiración todos los días', 'Inspiration every day'),
  ('apresentacaoDoDiaTexto', 'Uma oração, um versículo e uma música para começar o dia. Quer outro? É só sortear de novo.', 'Una oración, un versículo y una canción para empezar el día. ¿Quiere otro? Solo sortee de nuevo.', 'A prayer, a verse and a song to start your day. Want another one? Just draw again.'),
  ('apresentacaoCompartilhe', 'Compartilhe a Palavra', 'Comparta la Palabra', 'Share the Word'),
  ('apresentacaoCompartilheTexto', 'Indique versículos a outras pessoas com um comentário e conheça os versículos marcantes de pessoas renomadas.', 'Recomiende versículos a otras personas con un comentario y conozca los versículos destacados de personas reconocidas.', 'Recommend verses to other people with a comment and discover the meaningful verses of well-known people.'),
  ('apresentacaoConta', 'Crie sua conta', 'Cree su cuenta', 'Create your account'),
  ('apresentacaoContaTexto', 'Com uma conta você guarda seu progresso de leitura e acessa todos os recursos. Se preferir, explore o app antes.', 'Con una cuenta guarda su progreso de lectura y accede a todos los recursos. Si prefiere, explore la aplicación antes.', 'With an account you keep your reading progress and get access to every feature. If you prefer, explore the app first.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
