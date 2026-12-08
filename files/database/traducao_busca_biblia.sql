-- Traduções da tela "Buscar na Bíblia" (rota /busca-biblia; tela própria, não é aba; item do menu Bíblia):
-- versículos que contêm um texto (GET /v1/biblia/busca/:versaId), na versão da leitura, com filtro por livro.
-- Idempotente: só insere chaves inexistentes.
-- Chaves já existentes reutilizadas: versao, nenhumaVersaoDisponivel (traducao_biblia_leitura.sql), livro
-- (traducao_grupo_leitura.sql), abrirNaLeitura (traducao_versiculo_indicado.sql), tentarNovamente, voltar,
-- ocultarAcoes e exibirAcoes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  -- título (também a menu_chave do item de menu)
  ('buscaBiblia', 'Buscar na Bíblia', 'Buscar en la Biblia', 'Search the Bible'),

  -- filtros e campo
  ('todosLivros', 'Todos os livros', 'Todos los libros', 'All books'),
  ('buscaBibliaCampo', 'Palavra ou trecho', 'Palabra o fragmento', 'Word or phrase'),
  ('buscar', 'Buscar', 'Buscar', 'Search'),
  ('buscaTextoInvalido', 'Digite de 2 a 100 caracteres para buscar', 'Escribe de 2 a 100 caracteres para buscar',
   'Type 2 to 100 characters to search'),

  -- resultados
  ('buscaBibliaDica', 'Busque uma palavra ou trecho na versão escolhida, sem se preocupar com acentos.',
   'Busca una palabra o fragmento en la versión elegida, sin preocuparte por los acentos.',
   'Search for a word or phrase in the chosen version; accents don''t matter.'),
  ('nenhumVersiculoEncontrado', 'Nenhum versículo encontrado', 'Ningún versículo encontrado', 'No verses found'),
  ('versiculosEncontrados', 'versículos encontrados', 'versículos encontrados', 'verses found'),
  ('carregarMais', 'Carregar mais', 'Cargar más', 'Load more')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Reativa as chaves reutilizadas, caso alguma tenha sido inativada.
UPDATE public.traducao
SET trad_status = true, updated_at = now()
WHERE trad_status = false
  AND trad_chave IN ('versao', 'nenhumaVersaoDisponivel', 'livro', 'abrirNaLeitura');
