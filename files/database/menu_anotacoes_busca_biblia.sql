-- Itens de menu "Minhas anotações" (rota /minhas-anotacoes) e "Buscar na Bíblia" (rota /busca-biblia), filhos do
-- mesmo menu da leitura da Bíblia (o pai do item com menu_rota = '/biblia-leitura'), logo depois dos irmãos já
-- cadastrados, nesta ordem. Mesmo padrão de menu_historico_leitura.sql.
-- menu_icone: chave de IconsMap.mdiIcons (app/lib/config/icons_map.dart).
-- Cada item recebe os mesmos perfis (menu_perfil) do item da leitura.
--
-- Idempotente, pela rota: não duplica os itens nem os perfis. Se o menu da leitura não existir, nada é inserido
-- (cadastre os itens pela tela /menu, como filhos do menu Bíblia).
-- Traduções das chaves dos itens: traducao_minhas_anotacoes.sql e traducao_busca_biblia.sql.

-- Minhas anotações
WITH leitura AS (
  SELECT m.menu_id, m.menu_parent_id
  FROM public.menu m
  WHERE m.menu_rota = '/biblia-leitura'
  ORDER BY m.menu_id
  LIMIT 1
)
INSERT INTO public.menu (menu_nome, menu_chave, menu_icone, menu_sequencia, menu_parent_id, menu_rota, menu_ativo)
SELECT 'Minhas anotações', 'minhasAnotacoes', 'note-text-outline',
       COALESCE((SELECT MAX(i.menu_sequencia) FROM public.menu i
                 WHERE i.menu_parent_id IS NOT DISTINCT FROM l.menu_parent_id), 0) + 1,
       l.menu_parent_id, '/minhas-anotacoes', true
FROM leitura l
WHERE NOT EXISTS (SELECT 1 FROM public.menu m WHERE m.menu_rota = '/minhas-anotacoes');

-- Buscar na Bíblia
WITH leitura AS (
  SELECT m.menu_id, m.menu_parent_id
  FROM public.menu m
  WHERE m.menu_rota = '/biblia-leitura'
  ORDER BY m.menu_id
  LIMIT 1
)
INSERT INTO public.menu (menu_nome, menu_chave, menu_icone, menu_sequencia, menu_parent_id, menu_rota, menu_ativo)
SELECT 'Buscar na Bíblia', 'buscaBiblia', 'text-search',
       COALESCE((SELECT MAX(i.menu_sequencia) FROM public.menu i
                 WHERE i.menu_parent_id IS NOT DISTINCT FROM l.menu_parent_id), 0) + 1,
       l.menu_parent_id, '/busca-biblia', true
FROM leitura l
WHERE NOT EXISTS (SELECT 1 FROM public.menu m WHERE m.menu_rota = '/busca-biblia');

-- Perfis: os mesmos do item da leitura.
INSERT INTO public.menu_perfil (menu_id, perf_id)
SELECT h.menu_id, mp.perf_id
FROM public.menu h
JOIN public.menu l ON l.menu_rota = '/biblia-leitura'
JOIN public.menu_perfil mp ON mp.menu_id = l.menu_id
WHERE h.menu_rota IN ('/minhas-anotacoes', '/busca-biblia')
  AND NOT EXISTS (
    SELECT 1 FROM public.menu_perfil x WHERE x.menu_id = h.menu_id AND x.perf_id = mp.perf_id
  );
