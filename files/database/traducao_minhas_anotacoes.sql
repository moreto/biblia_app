-- Traduções da tela "Minhas anotações" (rota /minhas-anotacoes; tela própria, não é aba; item do menu Bíblia):
-- anotações feitas na leitura, de todas as versões, com busca e filtro por tag.
-- Idempotente: só insere chaves inexistentes.
-- Chaves já existentes reutilizadas: todos (traducao_biblia_leitura.sql), excluir, cancelar
-- (traducao_configuracao.sql), atualizar, tentarNovamente, voltar, ocultarAcoes e exibirAcoes.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  -- título (também a menu_chave do item de menu)
  ('minhasAnotacoes', 'Minhas anotações', 'Mis anotaciones', 'My notes'),

  -- busca e lista
  ('buscarAnotacoes', 'Buscar nas anotações', 'Buscar en las anotaciones', 'Search notes'),
  ('nenhumaAnotacao', 'Você ainda não fez anotações. Na leitura, selecione um trecho e toque em "Anotação".',
   'Aún no hiciste anotaciones. En la lectura, selecciona un fragmento y toca "Nota".',
   'You have no notes yet. While reading, select a passage and tap "Note".'),
  ('nenhumaAnotacaoNoFiltro', 'Nenhuma anotação neste filtro', 'Ninguna anotación en este filtro', 'No notes in this filter'),

  -- exclusão
  ('excluirAnotacao', 'Excluir anotação?', '¿Eliminar anotación?', 'Delete note?')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Reativa as chaves reutilizadas, caso alguma tenha sido inativada.
UPDATE public.traducao
SET trad_status = true, updated_at = now()
WHERE trad_status = false
  AND trad_chave IN ('todos', 'excluir', 'cancelar');
