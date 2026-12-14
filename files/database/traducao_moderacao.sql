-- Traduções da moderação no app: folha "Denunciar" (DenunciaSheet, em mensagens recebidas, indicações recebidas e
-- comunidades) e tela "Moderação" (rota /moderacao, fila do Administrador: ModeracaoFilaView e
-- ModeracaoDetalheDialog), mais o ditado e a conferência da mensagem na folha "Compartilhar"
-- (CompartilharTrechoSheet). As mensagens de erro da API estão em biblia_api/files/database/traducao_moderacao_api.sql.
-- Idempotente: só insere chaves inexistentes. Chaves já existentes reutilizadas: voltar, ocultarAcoes, exibirAcoes,
-- atualizar, tentarNovamente, cancelar, fechar, situacao, enviadoEm, origem, registroNaoEncontrado,
-- respostaApiInvalida, acessoNegado.
INSERT INTO public.traducao (trad_chave, trad_pt_br, trad_es_es, trad_en_us, usua_id, trad_status, created_at)
SELECT v.trad_chave, v.trad_pt_br, v.trad_es_es, v.trad_en_us, 1, true, now()
FROM (VALUES
  -- denúncia
  ('denunciar', 'Denunciar', 'Denunciar', 'Report'),
  ('denunciaEnviada', 'Denúncia enviada. Obrigado por ajudar a cuidar da comunidade.',
   'Denuncia enviada. Gracias por ayudar a cuidar de la comunidad.', 'Report sent. Thank you for helping keep the community safe.'),
  ('denunciaExplicacao', 'A equipe vai analisar o conteúdo. Quem escreveu não fica sabendo quem denunciou.',
   'El equipo revisará el contenido. Quien lo escribió no sabrá quién lo denunció.',
   'The team will review the content. The author will not know who reported it.'),
  ('motivo', 'Motivo', 'Motivo', 'Reason'),
  ('detalheOpcional', 'Detalhe (opcional)', 'Detalle (opcional)', 'Details (optional)'),
  ('informeMotivoDenuncia', 'Escolha o motivo da denúncia', 'Elige el motivo de la denuncia', 'Choose the reason for the report'),
  ('detalheDenunciaMuitoLongo', 'O detalhe pode ter até 256 caracteres', 'El detalle puede tener hasta 256 caracteres',
   'Details can have up to 256 characters'),
  ('denunciaMotivoOfensivo', 'Ofensivo', 'Ofensivo', 'Offensive'),
  ('denunciaMotivoSpam', 'Spam ou propaganda', 'Spam o publicidad', 'Spam or advertising'),
  ('denunciaMotivoGolpe', 'Golpe ou fraude', 'Estafa o fraude', 'Scam or fraud'),
  ('denunciaMotivoDadosPessoais', 'Expõe dados pessoais', 'Expone datos personales', 'Exposes personal data'),
  ('denunciaMotivoOutro', 'Outro', 'Otro', 'Other'),
  -- fila de moderação
  ('moderacao', 'Moderação', 'Moderación', 'Moderation'),
  ('nenhumItemModeracao', 'Nenhum conteúdo nesta situação', 'Ningún contenido en esta situación', 'No content in this status'),
  ('moderacaoStatusPendente', 'Pendentes', 'Pendientes', 'Pending'),
  ('moderacaoStatusMantido', 'Mantidos', 'Mantenidos', 'Kept'),
  ('moderacaoStatusOculto', 'Ocultos', 'Ocultos', 'Hidden'),
  ('moderacaoTipoMensagem', 'Mensagem', 'Mensaje', 'Message'),
  ('moderacaoTipoMensagemResposta', 'Resposta de mensagem', 'Respuesta de mensaje', 'Message reply'),
  ('moderacaoTipoComunidade', 'Comunidade', 'Comunidad', 'Community'),
  ('moderacaoTipoLeitura', 'Grupo de leitura', 'Grupo de lectura', 'Reading group'),
  ('moderacaoTipoLeituraAgenda', 'Agenda do grupo de leitura', 'Agenda del grupo de lectura', 'Reading group schedule'),
  ('moderacaoTipoLeituraAgendaAtividade', 'Atividade do grupo de leitura', 'Actividad del grupo de lectura',
   'Reading group activity'),
  ('moderacaoTipoIndicacao', 'Comentário de indicação', 'Comentario de recomendación', 'Recommendation comment'),
  ('moderacaoTipoComentarioVersao', 'Comentário público de versão', 'Comentario público de versión',
   'Public version comment'),
  ('moderacaoTipoUsuario', 'Nome de usuário', 'Nombre de usuario', 'User name'),
  ('moderacaoTipoDesconhecido', 'Conteúdo', 'Contenido', 'Content'),
  ('denuncias', 'Denúncias', 'Denuncias', 'Reports'),
  ('filtroTermos', 'Filtro', 'Filtro', 'Filter'),
  ('autor', 'Autor', 'Autor', 'Author'),
  ('autorContaExcluida', 'Conta excluída', 'Cuenta eliminada', 'Deleted account'),
  ('moderacaoOrigemFiltro', 'Filtro automático', 'Filtro automático', 'Automatic filter'),
  ('moderacaoOrigemDenuncia', 'Denúncia de usuário', 'Denuncia de usuario', 'User report'),
  ('observacao', 'Observação', 'Observación', 'Note'),
  ('observacaoOpcional', 'Observação (opcional)', 'Observación (opcional)', 'Note (optional)'),
  ('observacaoMuitoLonga', 'A observação pode ter até 256 caracteres', 'La observación puede tener hasta 256 caracteres',
   'The note can have up to 256 characters'),
  ('moderacaoOcultarExplicacao',
   'Ocultar esconde o conteúdo de todos: títulos e nomes passam a "Conteúdo removido pela moderação" e os demais textos são apagados.',
   'Ocultar esconde el contenido para todos: títulos y nombres pasan a "Contenido eliminado por la moderación" y los demás textos se borran.',
   'Hiding removes the content for everyone: titles and names become "Content removed by moderation" and other text is deleted.'),
  ('manter', 'Manter', 'Mantener', 'Keep'),
  ('ocultar', 'Ocultar', 'Ocultar', 'Hide'),
  ('decididoEm', 'Decidido em', 'Decidido el', 'Decided on'),
  ('moderacaoDecidida', 'Decisão registrada', 'Decisión registrada', 'Decision saved'),
  -- folha "Compartilhar"
  ('faleMensagem', 'Fale a mensagem', 'Diga el mensaje', 'Say the message'),
  ('mensagemCompartilharMuitoLonga', 'A mensagem pode ter até 500 caracteres',
   'El mensaje puede tener hasta 500 caracteres', 'The message can have up to 500 characters')
) AS v (trad_chave, trad_pt_br, trad_es_es, trad_en_us)
WHERE NOT EXISTS (SELECT 1 FROM public.traducao t WHERE t.trad_chave = v.trad_chave);
