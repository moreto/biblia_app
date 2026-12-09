-- Traduções da leitura offline sem login (AcessoOffline): atalho na home e no login, aviso global de conexão
-- (AvisoConexao) e estado da leitura sem sessão (BibliaLeituraView, LeituraOfflineUseCase). Idempotente: só insere
-- chaves inexistentes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('semConexaoAviso',
   'Você está offline. Toque para testar a conexão',
   'Estás sin conexión. Toca para probar la conexión',
   'You are offline. Tap to test the connection'),
  ('lerBibliaOffline', 'Ler a Bíblia offline', 'Leer la Biblia sin conexión', 'Read the Bible offline'),
  ('lerBibliaOfflineDescricao',
   'Sua versão baixada, sem precisar entrar',
   'Tu versión descargada, sin necesidad de iniciar sesión',
   'Your downloaded version, no sign-in needed'),
  ('lerBibliaOfflineComoLiberar',
   'Entre e baixe uma versão para ler sem conexão',
   'Inicia sesión y descarga una versión para leer sin conexión',
   'Sign in and download a version to read offline'),
  ('lerBibliaOfflineComoLiberarMensagem',
   'Para ler sem entrar e sem conexão, entre na sua conta, abra a leitura e toque em "Baixar para ler offline". Depois disso, a Bíblia baixada abre por aqui',
   'Para leer sin iniciar sesión y sin conexión, inicia sesión, abre la lectura y toca "Descargar para leer sin conexión". Después, la Biblia descargada se abre desde aquí',
   'To read without signing in or a connection, sign in, open the reading and tap "Download to read offline". After that, the downloaded Bible opens from here'),
  ('leituraOfflineSemLogin', 'Leitura offline', 'Lectura sin conexión', 'Offline reading'),
  ('leituraOfflineSemLoginMensagem',
   'Você está lendo sem entrar. Suas marcações ficam no aparelho e serão enviadas quando você entrar',
   'Estás leyendo sin iniciar sesión. Tus marcas quedan en el dispositivo y se enviarán cuando inicies sesión',
   'You are reading without signing in. Your marks stay on this device and will be sent when you sign in'),
  ('entreParaBaixarVersao',
   'Entre na sua conta para baixar a versão',
   'Inicia sesión para descargar la versión',
   'Sign in to download the version')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
