-- Traduções da foto do perfil (tela "Meus dados": avatar, opções da foto e mensagens) e do erro da API
-- PUT /v1/usuario/imagem. Rode depois de usuario_imagem.sql (API). Idempotente: só insere chaves inexistentes.
BEGIN;

INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('fotoPerfil', 'Foto do perfil', 'Foto de perfil', 'Profile photo'),
  ('verFoto', 'Ver foto', 'Ver foto', 'View photo'),
  ('tirarFoto', 'Tirar foto', 'Tomar foto', 'Take photo'),
  ('cameraSemPermissao', 'Permita o acesso à câmera nos ajustes do aparelho para tirar a foto.',
   'Permita el acceso a la cámara en los ajustes del dispositivo para tomar la foto.',
   'Allow camera access in the device settings to take the photo.'),
  ('cameraIndisponivel', 'Não foi possível abrir a câmera.', 'No fue posible abrir la cámara.',
   'Could not open the camera.'),
  ('escolherFoto', 'Escolher foto', 'Elegir foto', 'Choose photo'),
  ('trocarFoto', 'Trocar foto', 'Cambiar foto', 'Change photo'),
  ('removerFoto', 'Remover foto', 'Quitar foto', 'Remove photo'),
  ('fotoAtualizada', 'Foto do perfil atualizada', 'Foto de perfil actualizada', 'Profile photo updated'),
  ('fotoRemovida', 'Foto do perfil removida', 'Foto de perfil eliminada', 'Profile photo removed'),
  ('fotoMuitoGrande', 'A imagem passa de 30 MB.', 'La imagen supera los 30 MB.', 'The image is larger than 30 MB.'),
  ('imagemInvalida', 'Não foi possível ler a imagem. Escolha uma foto JPG, PNG ou WEBP.',
   'No fue posible leer la imagen. Elija una foto JPG, PNG o WEBP.',
   'Could not read the image. Choose a JPG, PNG or WEBP photo.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

COMMIT;

-- Conferência
-- SELECT trad_chave, trad_pt_br FROM public.traducao WHERE trad_chave LIKE '%oto%' OR trad_chave = 'imagemInvalida';
