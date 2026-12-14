-- Item de menu "Moderação" (rota /moderacao), irmão do item de administração de menus (menu_rota = '/menu'), logo
-- depois dos irmãos já cadastrados. menu_icone: chave de IconsMap.mdiIcons (app/lib/config/icons_map.dart).
-- O item recebe só os perfis de nível 1 (Administrador): a API também recusa a fila (403 acessoNegado) aos demais.
--
-- Idempotente, pela rota: não duplica o item nem os perfis. Se o item /menu não existir, nada é inserido
-- (cadastre o item pela tela /menu).
WITH administracao AS (
  SELECT m.menu_parent_id
  FROM public.menu m
  WHERE m.menu_rota = '/menu'
  ORDER BY m.menu_id
  LIMIT 1
)
INSERT INTO public.menu (menu_nome, menu_chave, menu_icone, menu_sequencia, menu_parent_id, menu_rota, menu_ativo)
SELECT 'Moderação', 'moderacao', 'shield-check-outline',
       COALESCE((SELECT MAX(i.menu_sequencia) FROM public.menu i
                 WHERE i.menu_parent_id IS NOT DISTINCT FROM a.menu_parent_id), 0) + 1,
       a.menu_parent_id, '/moderacao', true
FROM administracao a
WHERE NOT EXISTS (SELECT 1 FROM public.menu m WHERE m.menu_rota = '/moderacao');

INSERT INTO public.menu_perfil (menu_id, perf_id)
SELECT m.menu_id, p.perf_id
FROM public.menu m
JOIN public.perfil p ON p.perf_nivel = 1
WHERE m.menu_rota = '/moderacao'
  AND NOT EXISTS (SELECT 1 FROM public.menu_perfil x WHERE x.menu_id = m.menu_id AND x.perf_id = p.perf_id);
