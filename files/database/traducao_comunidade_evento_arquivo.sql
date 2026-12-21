-- Traduções dos arquivos dos eventos da comunidade (seção "Arquivos" do detalhe do evento: folhetos em PDF, imagens
-- e a capa) e das mensagens da API de arquivos (/v1/comunidade-evento-arquivo). Rode depois de
-- traducao_comunidade_evento.sql. Idempotente: só insere chaves inexistentes (eventoArquivosMaximo ficou sem uso: o
-- limite de arquivos por evento passou a vir do plano da comunidade, com eventoArquivosLimitePlano).
-- Chaves já existentes reutilizadas: confirmar, cancelar, confirmarExclusao, registroSalvo, registroExcluido.
BEGIN;

INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  -- Seção "Arquivos" do detalhe do evento
  ('eventoArquivos', 'Arquivos', 'Archivos', 'Files'),
  ('eventoArquivosNenhum', 'Nenhum arquivo neste evento.', 'Ningún archivo en este evento.', 'No files in this event.'),
  ('eventoArquivosErro', 'Não foi possível carregar os arquivos.', 'No fue posible cargar los archivos.',
   'Could not load the files.'),
  ('eventoAdicionarImagem', 'Adicionar imagem', 'Agregar imagen', 'Add image'),
  ('eventoAdicionarPdf', 'Adicionar PDF', 'Agregar PDF', 'Add PDF'),
  ('eventoArquivosDica', 'Imagens (JPG, PNG ou WEBP) ou PDF de até 10 MB. A primeira imagem vira a capa do evento.',
   'Imágenes (JPG, PNG o WEBP) o PDF de hasta 10 MB. La primera imagen será la portada del evento.',
   'Images (JPG, PNG or WEBP) or PDF up to 10 MB. The first image becomes the event cover.'),
  ('eventoCapa', 'Capa', 'Portada', 'Cover'),
  ('eventoDefinirCapa', 'Usar como capa', 'Usar como portada', 'Use as cover'),
  ('eventoRemoverCapa', 'Deixar de ser a capa', 'Quitar de la portada', 'Remove as cover'),
  ('eventoExcluirArquivo', 'Excluir arquivo', 'Eliminar archivo', 'Delete file'),
  ('eventoArquivoEnviado', 'Arquivo enviado', 'Archivo enviado', 'File uploaded'),
  -- Limite de arquivos por evento do plano da comunidade (recurso arquivosEvento)
  ('eventoArquivosLimitePlano', 'O evento chegou ao limite de arquivos do plano da comunidade. Exclua um ou veja os planos.',
   'El evento alcanzó el límite de archivos del plan de la comunidad. Elimine uno o vea los planes.',
   'The event has reached the community plan''s file limit. Delete one or see the plans.'),
  ('planoRecursoArquivosEvento', 'Arquivos por evento', 'Archivos por evento', 'Files per event'),
  -- Texto opcional das imagens
  ('eventoImagemTexto', 'Texto da imagem', 'Texto de la imagen', 'Image text'),
  ('eventoImagemTextoOpcional', 'Texto da imagem (opcional)', 'Texto de la imagen (opcional)', 'Image text (optional)'),
  ('eventoAdicionarTexto', 'Adicionar texto', 'Agregar texto', 'Add text'),
  ('eventoEditarTexto', 'Editar texto', 'Editar texto', 'Edit text'),
  -- Validações no app, antes do envio
  ('arquivoMuitoGrande', 'O arquivo passa de 10 MB.', 'El archivo supera los 10 MB.', 'The file is larger than 10 MB.'),
  ('arquivoTipoInvalido', 'Escolha uma imagem JPG, PNG ou WEBP, ou um PDF.', 'Elija una imagen JPG, PNG o WEBP, o un PDF.',
   'Choose a JPG, PNG or WEBP image, or a PDF.'),
  ('arquivoEnvioFalhou', 'Não foi possível enviar o arquivo. Tente novamente.',
   'No fue posible enviar el archivo. Inténtelo de nuevo.', 'Could not upload the file. Please try again.'),
  -- Mensagens da API
  ('arquivoInvalido', 'O arquivo enviado não é uma imagem (JPG, PNG ou WEBP) ou PDF de até 10 MB.',
   'El archivo enviado no es una imagen (JPG, PNG o WEBP) o PDF de hasta 10 MB.',
   'The uploaded file is not an image (JPG, PNG or WEBP) or PDF up to 10 MB.'),
  ('eventoArquivosMaximo', 'O evento já tem 10 arquivos. Exclua um para adicionar outro.',
   'El evento ya tiene 10 archivos. Elimine uno para agregar otro.',
   'The event already has 10 files. Delete one to add another.'),
  ('eventoCapaInvalida', 'Só imagens podem ser a capa do evento.', 'Solo las imágenes pueden ser la portada del evento.',
   'Only images can be the event cover.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

COMMIT;

-- Conferência
-- SELECT trad_chave, trad_pt_br FROM public.traducao WHERE trad_chave LIKE '%rquivo%' OR trad_chave LIKE 'eventoCapa%';
