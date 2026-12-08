-- Traduções da seção "Neste aparelho" da aba Configurações de "Meus dados" (rota /usuario): tema, idioma e lembrete
-- diário de leitura (notificação local, agendada no aparelho).
-- Idempotente: só insere chaves inexistentes.
-- Chaves já existentes reutilizadas: tema, sistema, idioma, claro, creme e escuro (traducao_biblia_leitura.sql).
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  ('nesteAparelho', 'Neste aparelho', 'En este dispositivo', 'On this device'),

  -- lembrete diário de leitura
  ('lembreteLeitura', 'Lembrete diário de leitura', 'Recordatorio diario de lectura', 'Daily reading reminder'),
  ('lembreteLeituraDescricao', 'Uma notificação por dia, no horário escolhido',
   'Una notificación al día, a la hora elegida', 'One notification a day, at the chosen time'),
  ('horario', 'Horário', 'Hora', 'Time'),
  ('permissaoNotificacaoNegada', 'Permita as notificações do app nos ajustes do aparelho para receber o lembrete',
   'Permite las notificaciones de la app en los ajustes del dispositivo para recibir el recordatorio',
   'Allow the app''s notifications in the device settings to get the reminder'),

  -- a notificação
  ('lembreteLeituraTitulo', 'Hora da leitura', 'Hora de la lectura', 'Time to read'),
  ('lembreteLeituraTexto', 'Separe alguns minutos para a Palavra hoje.', 'Dedica unos minutos a la Palabra hoy.',
   'Take a few minutes for the Word today.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Reativa as chaves reutilizadas, caso alguma tenha sido inativada.
UPDATE public.traducao
SET trad_status = true, updated_at = now()
WHERE trad_status = false
  AND trad_chave IN ('tema', 'sistema', 'idioma', 'claro', 'creme', 'escuro');
