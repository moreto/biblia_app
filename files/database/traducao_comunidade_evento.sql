-- Traduções da agenda da comunidade (tela /comunidade-eventos/:comuId, detalhe do evento, formulário, presenças e
-- check-in, card "Próximos eventos" da Dashboard e mensagens da API de eventos). Idempotente: só insere chaves
-- inexistentes; no fim, atualiza as descrições dos planos da comunidade se ainda estiverem com o texto antigo.
-- Chaves já existentes reutilizadas: titulo, limpar, repeticao, fimRepeticao, fechar,
-- tentarNovamente, compartilhar, cancelar, confirmarExclusao, registroSalvo, registroExcluido,
-- atualizar, voltar, ok, error.
-- Card da Dashboard (proximosEventos, nenhumEventoProximo): em biblia_api/files/database/dashboard_card.sql.
-- Recurso do plano (planoRecursoEventos): em traducao_plano.sql.
BEGIN;

INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  -- Genéricas (podem já existir)
  ('descricao', 'Descrição', 'Descripción', 'Description'),
  ('confirmar', 'Confirmar', 'Confirmar', 'Confirm'),
  ('planoRecursoEventos', 'Eventos ativos', 'Eventos activos', 'Active events'),
  -- Meses abreviados (dia do evento)
  ('mesAbrev1', 'jan', 'ene', 'jan'),
  ('mesAbrev2', 'fev', 'feb', 'feb'),
  ('mesAbrev3', 'mar', 'mar', 'mar'),
  ('mesAbrev4', 'abr', 'abr', 'apr'),
  ('mesAbrev5', 'mai', 'may', 'may'),
  ('mesAbrev6', 'jun', 'jun', 'jun'),
  ('mesAbrev7', 'jul', 'jul', 'jul'),
  ('mesAbrev8', 'ago', 'ago', 'aug'),
  ('mesAbrev9', 'set', 'sep', 'sep'),
  ('mesAbrev10', 'out', 'oct', 'oct'),
  ('mesAbrev11', 'nov', 'nov', 'nov'),
  ('mesAbrev12', 'dez', 'dic', 'dec'),
  -- Dias da semana abreviados (evento diário)
  ('diaSemanaAbrev1', 'Seg', 'Lun', 'Mon'),
  ('diaSemanaAbrev2', 'Ter', 'Mar', 'Tue'),
  ('diaSemanaAbrev3', 'Qua', 'Mié', 'Wed'),
  ('diaSemanaAbrev4', 'Qui', 'Jue', 'Thu'),
  ('diaSemanaAbrev5', 'Sex', 'Vie', 'Fri'),
  ('diaSemanaAbrev6', 'Sáb', 'Sáb', 'Sat'),
  ('diaSemanaAbrev7', 'Dom', 'Dom', 'Sun'),
  ('eventoDiasSemana', 'Dias da semana', 'Días de la semana', 'Days of the week'),
  -- Tela
  ('eventos', 'Eventos', 'Eventos', 'Events'),
  ('eventosProximos', 'Próximos', 'Próximos', 'Upcoming'),
  ('eventosPassados', 'Passados', 'Pasados', 'Past'),
  ('eventosRealizados', 'Realizados', 'Realizados', 'Held'),
  ('eventosProximos90', 'Próximos 90 dias', 'Próximos 90 días', 'Next 90 days'),
  ('eventosCheckins', 'Presenças', 'Asistencias', 'Check-ins'),
  ('nenhumEvento', 'Nenhum evento marcado.', 'Ningún evento programado.', 'No events scheduled.'),
  ('nenhumEventoGerencia', 'Nenhum evento marcado. Toque em Novo evento para criar.',
   'Ningún evento programado. Toque en Nuevo evento para crear.', 'No events scheduled. Tap New event to create one.'),
  ('novoEvento', 'Novo evento', 'Nuevo evento', 'New event'),
  ('editarEvento', 'Editar evento', 'Editar evento', 'Edit event'),
  -- Marcas e respostas
  ('eventoCanceladoMarca', 'Cancelado', 'Cancelado', 'Cancelled'),
  ('eventoRemarcado', 'Remarcado', 'Reprogramado', 'Rescheduled'),
  ('eventoPublico', 'Público', 'Público', 'Public'),
  ('eventoPublicoTexto', 'Qualquer usuário vê e confirma presença; senão, só os membros.',
   'Cualquier usuario lo ve y confirma asistencia; si no, solo los miembros.',
   'Any user can see it and RSVP; otherwise, members only.'),
  ('eventoRecorrenciaDiaria', 'Diário', 'Diario', 'Daily'),
  ('eventoOutrasDatas', 'Outras datas', 'Otras fechas', 'Other dates'),
  ('eventoRecorrenciaSemanal', 'Semanal', 'Semanal', 'Weekly'),
  ('eventoRecorrenciaQuinzenal', 'Quinzenal', 'Quincenal', 'Every two weeks'),
  ('eventoRecorrenciaMensal', 'Mensal', 'Mensual', 'Monthly'),
  ('eventoNaoRepete', 'Não repete', 'No se repite', 'Does not repeat'),
  ('eventoVou', 'Vou', 'Voy', 'Going'),
  ('eventoTalvez', 'Talvez', 'Quizás', 'Maybe'),
  ('eventoNaoVou', 'Não vou', 'No voy', 'Not going'),
  ('eventoListaEspera', 'Lista de espera', 'Lista de espera', 'Waitlist'),
  ('eventoNaListaEspera', 'As vagas estão preenchidas: você está na lista de espera e entra se alguém desistir.',
   'Los cupos están completos: está en la lista de espera y entra si alguien desiste.',
   'All spots are taken: you are on the waitlist and get in if someone drops out.'),
  ('eventoRespostaSalva', 'Resposta registrada', 'Respuesta registrada', 'Response saved'),
  ('eventoSuaResposta', 'Sua resposta', 'Su respuesta', 'Your response'),
  ('eventoSemResposta', 'Sem resposta', 'Sin respuesta', 'No response'),
  -- Detalhe
  ('eventoPresenca', 'Presença', 'Asistencia', 'Attendance'),
  ('eventoVagasRestantes', 'Vagas restantes', 'Cupos disponibles', 'Spots left'),
  ('eventoAdicionarAgenda', 'Adicionar à agenda', 'Agregar al calendario', 'Add to calendar'),
  ('eventoLembrete', 'Lembrete', 'Recordatorio', 'Reminder'),
  ('eventoLembreteTexto', 'Começa em 1 hora:', 'Comienza en 1 hora:', 'Starts in 1 hour:'),
  ('eventoLembreteAgendado', 'Lembrete agendado para 1 hora antes', 'Recordatorio programado para 1 hora antes',
   'Reminder set for 1 hour before'),
  ('eventoLembreteCancelado', 'Lembrete cancelado', 'Recordatorio cancelado', 'Reminder cancelled'),
  ('lembreteIndisponivel', 'Falta menos de 1 hora: não dá mais para agendar o lembrete.',
   'Falta menos de 1 hora: ya no se puede programar el recordatorio.',
   'Less than 1 hour left: the reminder can no longer be set.'),
  ('lembretePermissaoNegada', 'Permita as notificações do app para receber o lembrete.',
   'Permita las notificaciones de la app para recibir el recordatorio.',
   'Allow the app''s notifications to get the reminder.'),
  -- Liderança
  ('eventoLideranca', 'Liderança', 'Liderazgo', 'Leadership'),
  ('eventoPresencas', 'Presenças e check-in', 'Asistencia y check-in', 'Attendance and check-in'),
  ('eventoPresentes', 'Presentes', 'Presentes', 'Present'),
  ('eventoNinguem', 'Ninguém para mostrar.', 'Nadie para mostrar.', 'No one to show.'),
  ('eventoRemarcarData', 'Remarcar esta data', 'Reprogramar esta fecha', 'Reschedule this date'),
  ('eventoCancelarData', 'Cancelar só esta data', 'Cancelar solo esta fecha', 'Cancel this date only'),
  ('eventoRestaurarData', 'Restaurar esta data', 'Restaurar esta fecha', 'Restore this date'),
  ('eventoCancelarEvento', 'Cancelar o evento', 'Cancelar el evento', 'Cancel the event'),
  ('eventoCancelarEventoTexto', 'Todas as datas serão canceladas e os membros serão avisados.',
   'Todas las fechas se cancelarán y se avisará a los miembros.',
   'All dates will be cancelled and members will be notified.'),
  ('eventoReativarEvento', 'Reativar o evento', 'Reactivar el evento', 'Reactivate the event'),
  ('eventoExcluir', 'Excluir o evento', 'Eliminar el evento', 'Delete the event'),
  ('eventoExcluirTexto', 'O evento será excluído com todas as datas e presenças.',
   'El evento se eliminará con todas las fechas y asistencias.',
   'The event will be deleted with all its dates and attendance.'),
  -- Formulário
  ('eventoInicio', 'Início', 'Inicio', 'Start'),
  ('eventoFim', 'Fim', 'Fin', 'End'),
  ('eventoLocal', 'Local', 'Lugar', 'Location'),
  ('eventoOutroLocal', 'Outro local', 'Otro lugar', 'Other location'),
  ('eventoLink', 'Link (on-line ou inscrição)', 'Enlace (en línea o inscripción)', 'Link (online or sign-up)'),
  ('eventoVagas', 'Vagas (vazio = sem limite)', 'Cupos (vacío = sin límite)', 'Spots (empty = unlimited)'),
  ('eventoAvisarMembros', 'Avisar os membros', 'Avisar a los miembros', 'Notify members'),
  ('eventoAvisarMembrosTexto', 'Cada membro recebe uma mensagem no app.', 'Cada miembro recibe un mensaje en la app.',
   'Each member gets a message in the app.'),
  -- Validação (App)
  ('eventoTituloObrigatorio', 'Informe o título do evento.', 'Ingrese el título del evento.', 'Enter the event title.'),
  ('eventoFimAntesInicio', 'O fim precisa ser depois do início.', 'El fin debe ser después del inicio.',
   'The end must be after the start.'),
  ('eventoDuracaoMaxima', 'O evento pode durar no máximo 31 dias.', 'El evento puede durar como máximo 31 días.',
   'The event can last at most 31 days.'),
  ('eventoLinkInvalido', 'Informe um link começando com https://.', 'Ingrese un enlace que empiece con https://.',
   'Enter a link starting with https://.'),
  ('eventoVagasInvalidas', 'As vagas precisam ser um número a partir de 1.', 'Los cupos deben ser un número desde 1.',
   'Spots must be a number from 1.'),
  ('eventoRecorrenciaFimInvalido', 'O fim da repetição não pode ser antes do início.',
   'El fin de la repetición no puede ser antes del inicio.', 'The repeat end cannot be before the start.'),
  ('eventoDiasObrigatorio', 'Escolha ao menos um dia da semana.', 'Elija al menos un día de la semana.',
   'Choose at least one day of the week.'),
  ('eventoInicioForaDosDias', 'O início precisa cair em um dos dias da semana escolhidos.',
   'El inicio debe caer en uno de los días de la semana elegidos.',
   'The start must fall on one of the chosen days of the week.'),
  -- Mensagens da API
  ('eventoDataInvalida', 'Esta data não faz parte do evento.', 'Esta fecha no forma parte del evento.',
   'This date is not part of the event.'),
  ('eventoCancelado', 'Esta data do evento foi cancelada.', 'Esta fecha del evento fue cancelada.',
   'This event date was cancelled.'),
  ('eventoEncerrado', 'Esta data do evento já terminou.', 'Esta fecha del evento ya terminó.',
   'This event date has already ended.')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);

-- Descrições dos planos da comunidade com os eventos (só se ainda estiverem com o texto sem eventos).
UPDATE public.traducao SET
  trad_pt_br = 'A comunidade com até 50 membros, 10 pessoas na liderança e 5 eventos ativos.',
  trad_es_es = 'La comunidad con hasta 50 miembros, 10 personas en el liderazgo y 5 eventos activos.',
  trad_en_us = 'The community with up to 50 members, 10 people in leadership and 5 active events.'
WHERE trad_chave = 'planoComunidadeGratisDescricao'
  AND trad_pt_br = 'A comunidade com até 50 membros e 10 pessoas na liderança.';

UPDATE public.traducao SET
  trad_pt_br = 'Membros, liderança e eventos sem limite. Assinado pelo criador da comunidade.',
  trad_es_es = 'Miembros, liderazgo y eventos sin límite. Lo suscribe el creador de la comunidad.',
  trad_en_us = 'Unlimited members, leadership and events. Subscribed by the community creator.'
WHERE trad_chave = 'planoComunidadePremiumDescricao'
  AND trad_pt_br = 'Membros e liderança sem limite. Assinado pelo criador da comunidade.';

COMMIT;

-- Conferência
-- SELECT trad_chave, trad_pt_br FROM public.traducao WHERE trad_chave LIKE 'evento%' ORDER BY trad_chave;
