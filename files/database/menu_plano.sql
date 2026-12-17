-- Item de menu "Meu plano" (rota /planos): o plano do usuário, o uso dos limites e a assinatura Premium nas lojas.
-- Fica junto do item "Minhas anotações" (o mesmo pai), logo depois dos irmãos já cadastrados; sem ele, junto do item
-- da leitura da Bíblia. menu_chave: tradução "meuPlano" (traducao_plano.sql). menu_icone: chave de
-- IconsMap.mdiIcons (app/lib/config/icons_map.dart).
-- O item recebe os mesmos perfis (menu_perfil) do item usado como referência.
-- O plano de cada comunidade não tem item de menu: abre pelo menu da comunidade em "Minhas comunidades".
--
-- Idempotente, pela rota: não duplica o item nem os perfis. Se nenhum dos itens de referência existir, nada é
-- inserido (cadastre o item pela tela /menu).
WITH referencia AS (
  SELECT m.menu_id, m.menu_parent_id
  FROM public.menu m
  WHERE m.menu_rota IN ('/minhas-anotacoes', '/biblia-leitura')
  ORDER BY (m.menu_rota = '/minhas-anotacoes') DESC, m.menu_id
  LIMIT 1
)
INSERT INTO public.menu (menu_nome, menu_chave, menu_icone, menu_sequencia, menu_parent_id, menu_rota, menu_ativo)
SELECT 'Meu plano', 'meuPlano', 'crown-outline',
       COALESCE((SELECT MAX(i.menu_sequencia) FROM public.menu i
                 WHERE i.menu_parent_id IS NOT DISTINCT FROM r.menu_parent_id), 0) + 1,
       r.menu_parent_id, '/planos', true
FROM referencia r
WHERE NOT EXISTS (SELECT 1 FROM public.menu m WHERE m.menu_rota = '/planos');

WITH referencia AS (
  SELECT m.menu_id
  FROM public.menu m
  WHERE m.menu_rota IN ('/minhas-anotacoes', '/biblia-leitura')
  ORDER BY (m.menu_rota = '/minhas-anotacoes') DESC, m.menu_id
  LIMIT 1
)
INSERT INTO public.menu_perfil (menu_id, perf_id)
SELECT p.menu_id, mp.perf_id
FROM public.menu p
CROSS JOIN referencia r
JOIN public.menu_perfil mp ON mp.menu_id = r.menu_id
WHERE p.menu_rota = '/planos'
  AND NOT EXISTS (
    SELECT 1 FROM public.menu_perfil x WHERE x.menu_id = p.menu_id AND x.perf_id = mp.perf_id
  );
