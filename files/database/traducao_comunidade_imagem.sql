-- Traduções das imagens da comunidade (seção "Imagens" do detalhe da comunidade e do menu de "Minhas comunidades") e
-- das mensagens da API (/v1/comunidade-imagem). Idempotente: só insere chaves inexistentes (comunidadeImagensMaximo
-- ficou sem uso: o limite passou a vir do plano da comunidade, com comunidadeImagensLimitePlano).
-- Rode também traducao_comunidade_evento_arquivo.sql e traducao_usuario_imagem.sql, de onde são reutilizadas:
-- eventoAdicionarImagem, eventoCapa, eventoDefinirCapa, eventoRemoverCapa, eventoAdicionarTexto, eventoEditarTexto,
-- eventoImagemTexto, eventoImagemTextoOpcional, arquivoMuitoGrande, arquivoEnvioFalhou, tirarFoto, imagemInvalida,
-- cameraSemPermissao e cameraIndisponivel.
BEGIN;

INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('comunidadeImagens', 'Imagens', 'Imágenes', 'Images'),
  ('comunidadeImagensLimitePlano',
   'A comunidade chegou ao limite de imagens do plano dela. Exclua uma ou veja os planos.',
   'La comunidad alcanzó el límite de imágenes de su plan. Elimine una o vea los planes.',
   'The community has reached its plan''s image limit. Delete one or see the plans.'),
  ('planoRecursoImagensComunidade', 'Imagens da comunidade', 'Imágenes de la comunidad', 'Community images'),
  ('comunidadeImagensNenhuma', 'Nenhuma imagem nesta comunidade.', 'Ninguna imagen en esta comunidad.',
   'No images in this community.'),
  ('comunidadeImagensErro', 'Não foi possível carregar as imagens.', 'No fue posible cargar las imágenes.',
   'Could not load the images.'),
  ('comunidadeImagensDica', 'JPG, PNG ou WEBP de até 10 MB. A primeira imagem vira a capa da comunidade.',
   'JPG, PNG o WEBP de hasta 10 MB. La primera imagen será la portada de la comunidad.',
   'JPG, PNG or WEBP up to 10 MB. The first image becomes the community cover.'),
  ('comunidadeImagensMaximo', 'A comunidade já tem 10 imagens. Exclua uma para adicionar outra.',
   'La comunidad ya tiene 10 imágenes. Elimine una para agregar otra.',
   'The community already has 10 images. Delete one to add another.'),
  ('comunidadeExcluirImagem', 'Excluir imagem', 'Eliminar imagen', 'Delete image')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

COMMIT;

-- Conferência
-- SELECT trad_chave, trad_pt_br FROM public.traducao WHERE trad_chave LIKE 'comunidade%mage%';
