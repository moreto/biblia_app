import 'package:material_ui/material_ui.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';

class IconsMap {
  static final Map<String, IconData> mdiIcons = {
    'home': MdiIcons.home,
    'cellphone-text': MdiIcons.cellphoneText,
    'factory': MdiIcons.factory,
    'message-fast-outline': MdiIcons.messageFastOutline,
    'account': MdiIcons.account,
    'account-alert': MdiIcons.accountAlert,
    'badge-account': MdiIcons.badgeAccount,
    'cog': MdiIcons.cog,
    'text-long': MdiIcons.textLong,
    'crane': MdiIcons.crane,
    'menu': MdiIcons.menu,
    // Card de versículo aleatório da dashboard (VersiculoView).
    'book-open-page-variant': MdiIcons.bookOpenPageVariant,
    'autorenew': MdiIcons.autorenew,
    'refresh': MdiIcons.refresh,
    // Reação de leitura do card de versículo (VersiculoView.iconeLido / iconeNaoLido).
    'check-circle': MdiIcons.checkCircle,
    'check-circle-outline': MdiIcons.checkCircleOutline,
    'comment-text-outline': MdiIcons.commentTextOutline,
    // Leitura: estado da indicação do versículo (BibliaLeituraView.iconeIndicadoSemComentario / iconeComentado).
    'comment-check-outline': MdiIcons.commentCheckOutline,
    'comment-text': MdiIcons.commentText,
    // Leitura da Bíblia (BibliaLeituraView.icone*); 'book-open-variant' também serve de menu_icone da leitura.
    'book-open-variant': MdiIcons.bookOpenVariant,
    'history': MdiIcons.history,
    // Configurações de leitura (BibliaLeituraView.iconeConfiguracoes): livro com engrenagem.
    'book-cog-outline': MdiIcons.bookCogOutline,
    // Configurações de leitura: versão da Bíblia e voz da narração.
    'book-multiple-outline': MdiIcons.bookMultipleOutline,
    'account-voice': MdiIcons.accountVoice,
    'book-multiple': MdiIcons.bookMultiple,
    'chevron-left': MdiIcons.chevronLeft,
    'chevron-right': MdiIcons.chevronRight,
    'progress-check': MdiIcons.progressCheck,
    // Leitura offline (BibliaLeituraView.iconeSemConexao / iconeSincronizar / iconeSincronizando / iconeBaixarVersao
    // / iconeVersaoBaixada).
    'cloud-off-outline': MdiIcons.cloudOffOutline,
    'cloud-upload-outline': MdiIcons.cloudUploadOutline,
    'cloud-sync-outline': MdiIcons.cloudSyncOutline,
    'download-outline': MdiIcons.downloadOutline,
    'cloud-check-outline': MdiIcons.cloudCheckOutline,
    // Indicação de versículo (VersiculoIndicacaoSheet).
    'thumb-up': MdiIcons.thumbUp,
    'thumb-up-outline': MdiIcons.thumbUpOutline,
    'delete-outline': MdiIcons.deleteOutline,
    'book-open-variant-outline': MdiIcons.bookOpenVariantOutline,
    'book-open-page-variant-outline': MdiIcons.bookOpenPageVariantOutline,
    // Card de música da dashboard (MusicaView.icone* e MusicaPlataforma.icone);
    // 'autorenew' e 'refresh' já mapeados acima.
    'music-note': MdiIcons.musicNote,
    'account-music-outline': MdiIcons.accountMusicOutline,
    'format-quote-open': MdiIcons.formatQuoteOpen,
    // Ícones de marca: o MDI os marcou como deprecated, mas seguem no pacote 3.1.0.
    // ignore: deprecated_member_use
    'spotify': MdiIcons.spotify,
    'music-circle': MdiIcons.musicCircle,
    // ignore: deprecated_member_use
    'apple': MdiIcons.apple,
    // Funcionalidades do app (tabela funcionalidade, coluna func_icone);
    // as demais chaves usadas lá já estão mapeadas acima.
    'login': MdiIcons.login,
    'theme-light-dark': MdiIcons.themeLightDark,
    'view-dashboard': MdiIcons.viewDashboard,
    'hands-pray': MdiIcons.handsPray,
    // Card de funcionalidades da home (FuncionalidadeView.iconeCard); 'refresh' já mapeado acima.
    'apps': MdiIcons.apps,
    // Cadastro de usuário (RegistroView.icone*) e link "Criar conta" do login.
    'account-plus-outline': MdiIcons.accountPlusOutline,
    'email-outline': MdiIcons.emailOutline,
    'lock-outline': MdiIcons.lockOutline,
    'lock-check-outline': MdiIcons.lockCheckOutline,
    'eye-outline': MdiIcons.eyeOutline,
    'eye-off-outline': MdiIcons.eyeOffOutline,
    'shield-check-outline': MdiIcons.shieldCheckOutline,
    'account-outline': MdiIcons.accountOutline,
    'at': MdiIcons.at,
    // Indicação de versículo: busca de usuários para indicar (VersiculoIndicacaoSheet).
    'account-search-outline': MdiIcons.accountSearchOutline,
    // Renomados (RenomadoView.iconeRenomado); também serve de menu_icone da tela. 'refresh' já mapeado acima.
    'account-star-outline': MdiIcons.accountStarOutline,
    // Comunidades (ComunidadeView.iconeComunidade e ComunidadeAba.minhas.icone); 'account-group-outline' também
    // serve de menu_icone da tela. 'refresh' já mapeado acima.
    'church': MdiIcons.church,
    'account-group-outline': MdiIcons.accountGroupOutline,
    'account-group': MdiIcons.accountGroup,
    // Cadastro de comunidades (ComunidadeView.iconeAdicionar / iconeAcoes / iconeEditar); 'delete-outline' já
    // mapeado acima.
    'plus': MdiIcons.plus,
    'dots-vertical': MdiIcons.dotsVertical,
    'pencil-outline': MdiIcons.pencilOutline,
    // Aba e cards de endereços das comunidades (ComunidadeAba.enderecos / ComunidadeEnderecoView.iconeEndereco).
    'map-marker-outline': MdiIcons.mapMarkerOutline,
    // Aba e cards de contatos das comunidades (ComunidadeAba.contatos / ComunidadeContatoView.iconeContato) e
    // campos de contato (ContatoCampo.icone); 'email-outline' e 'thumb-up-outline' já mapeados acima. Os ícones de
    // marca do MDI estão deprecados, então as redes usam ícones genéricos: WhatsApp 'chat-outline', Facebook
    // 'thumb-up-outline', Instagram 'camera-outline', YouTube 'play-box-outline', Telegram 'send' e Discord
    // 'forum-outline'.
    'card-account-phone-outline': MdiIcons.cardAccountPhoneOutline,
    'phone-outline': MdiIcons.phoneOutline,
    'phone-classic': MdiIcons.phoneClassic,
    'cellphone': MdiIcons.cellphone,
    'chat-outline': MdiIcons.chatOutline,
    'web': MdiIcons.web,
    // País do endereço da comunidade e do filtro de "Encontrar comunidades".
    'earth': MdiIcons.earth,
    'camera-outline': MdiIcons.cameraOutline,
    'play-box-outline': MdiIcons.playBoxOutline,
    'send': MdiIcons.send,
    'forum-outline': MdiIcons.forumOutline,
    // Aba "Usuários" das comunidades (ComunidadeAba.usuarios / ComunidadeUsuarioView.iconeUsuarios): lista vazia, ativar,
    // desativar e remover; busca e adicionar usam 'account-search-outline' e 'account-plus-outline' (já mapeados).
    'account-multiple-outline': MdiIcons.accountMultipleOutline,
    'account-check-outline': MdiIcons.accountCheckOutline,
    'account-cancel-outline': MdiIcons.accountCancelOutline,
    'account-remove-outline': MdiIcons.accountRemoveOutline,
    // Ícones dos tipos de comunidade (biblia.comunidade_tipo.ctip_icone), usados nos cards de "Minhas comunidades"
    // (ComunidadeView.iconeDaComunidade). 'church', 'account-group', 'account-group-outline' e 'hands-pray' já
    // mapeados acima; 'cathedral' não existe no MDI (cai no ícone padrão 'church').
    'temple-hindu': MdiIcons.templeHindu,
    'church-outline': MdiIcons.churchOutline,
    'cross': MdiIcons.cross,
    'home-group': MdiIcons.homeGroup,
    'home-heart': MdiIcons.homeHeart,
    'castle': MdiIcons.castle,
    'home-city-outline': MdiIcons.homeCityOutline,
    'home-city': MdiIcons.homeCity,
    'home-outline': MdiIcons.homeOutline,
    // Tela "Encontrar comunidades" (ComunidadeListaView.iconeEncontrar; também serve de menu_icone da rota
    // /comunidade-lista). Endereço usa 'map-marker-outline' (já mapeado).
    'map-search-outline': MdiIcons.mapSearchOutline,
    // Pedidos para entrar na comunidade (aba "Usuários" e detalhe em "Encontrar comunidades").
    'account-clock-outline': MdiIcons.accountClockOutline,
    // Detalhe da comunidade (ComunidadeDetalheDialog.iconeLideranca): seção de liderança (humanograma). Membros,
    // endereços e contatos usam 'account-multiple-outline', 'map-marker-outline' e 'card-account-phone-outline'.
    'sitemap-outline': MdiIcons.sitemapOutline,
    // Ações do detalhe da comunidade (ContatoAcao.icone e ComunidadeDetalheDialog.iconeCopiar): enviar e-mail,
    // abrir link e copiar. Ligar e WhatsApp usam 'phone-outline' e 'chat-outline' (já mapeados).
    'email-arrow-right-outline': MdiIcons.emailArrowRightOutline,
    'open-in-new': MdiIcons.openInNew,
    'content-copy': MdiIcons.contentCopy,
    // Aba "Liderança" (ComunidadeHumanogramaFormDialog.iconeCargo): campo de cargo. A aba usa 'sitemap-outline' e
    // cada pessoa 'account-outline' (já mapeados).
    'badge-account-horizontal-outline': MdiIcons.badgeAccountHorizontalOutline,
    // Tela "Indicações recebidas" (VersiculoIndicadoView): comentário e data. Indicação ('thumb-up-outline', também
    // menu_icone de /versiculo-indicado), abrir na leitura ('book-open-variant') e quem indicou ('account-outline')
    // já mapeados acima.
    'comment-quote-outline': MdiIcons.commentQuoteOutline,
    'clock-outline': MdiIcons.clockOutline,
    // Tela "Mensagens" (MensagemListaView / MensagemFiltro / MensagemDetalheDialog). 'email-outline' (não lida;
    // também menu_icone de /mensagem-lista), 'dots-vertical' e 'refresh' já mapeados acima.
    'email-open-outline': MdiIcons.emailOpenOutline,
    'email-check-outline': MdiIcons.emailCheckOutline,
    'email-mark-as-unread': MdiIcons.emailMarkAsUnread,
    'bell-outline': MdiIcons.bellOutline,
    'inbox-outline': MdiIcons.inboxOutline,
    'archive-outline': MdiIcons.archiveOutline,
    'archive-arrow-up-outline': MdiIcons.archiveArrowUpOutline,
    'message-reply-text-outline': MdiIcons.messageReplyTextOutline,
    // Envio de mensagem (MensagemEnvioView): botão "Nova mensagem" e título do sheet. Enviar ('send'), buscar
    // ('account-search-outline') e adicionar destinatário ('account-plus-outline') já mapeados acima.
    'email-plus-outline': MdiIcons.emailPlusOutline,
    'account-supervisor': MdiIcons.accountSupervisor,
    'toolbox-outline': MdiIcons.toolboxOutline,
    'book-heart-outline': MdiIcons.bookHeartOutline,
    'message-text-outline': MdiIcons.messageTextOutline,
    // Tela "Dicionário" (DicionarioView): 'book-alphabet' também é func_icone/menu_icone de /dicionario. Abrir
    // palavra ('chevron-right') e tentar novamente ('refresh') já mapeados acima.
    'book-alphabet': MdiIcons.bookAlphabet,
    'magnify': MdiIcons.magnify,
    'microphone': MdiIcons.microphone,
    'microphone-outline': MdiIcons.microphoneOutline,
    'close': MdiIcons.close,
    'text-search': MdiIcons.textSearch,
    'link-variant': MdiIcons.linkVariant,
    'alert-circle-outline': MdiIcons.alertCircleOutline,
    'alphabetical': MdiIcons.alphabetical,
    // Tela "Privacidade e consentimentos" (UsuarioConsentimentoView / ConsentimentoFinalidade): 'shield-account-outline'
    // também é func_icone/menu_icone de /usuario-consentimento. Dados religiosos ('hands-pray'), aceito
    // ('check-circle'), pendente ('alert-circle-outline'), histórico ('history') e atualizar ('refresh') já mapeados.
    'shield-account-outline': MdiIcons.shieldAccountOutline,
    'file-document-outline': MdiIcons.fileDocumentOutline,
    'shield-lock-outline': MdiIcons.shieldLockOutline,
    'check': MdiIcons.check,
    'check-all': MdiIcons.checkAll,
    'close-circle-outline': MdiIcons.closeCircleOutline,
    'cancel': MdiIcons.cancel,
    // Tela "Fale conosco" (FaleConoscoView / FaleConoscoFormDialog / FaleConoscoDetalheDialog): 'face-agent' também é
    // func_icone/menu_icone de /fale-conosco e marca as mensagens do atendimento. Nova mensagem
    // ('email-plus-outline'), respondido ('message-reply-text-outline'), fechado ('lock-outline'), enviar ('send'),
    // usuário ('account-outline') e atualizar ('refresh') já mapeados acima.
    'face-agent': MdiIcons.faceAgent,
    'ticket-outline': MdiIcons.ticketOutline,
    'progress-clock': MdiIcons.progressClock,
    'tag-outline': MdiIcons.tagOutline,
    // Atendimento do Fale Conosco (FaleConoscoAtendimentoView / FaleConoscoAtendimentoDetalheDialog). Tela e
    // mensagens do atendimento ('face-agent'), meus chamados ('account-check-outline'), contato ('email-outline',
    // 'phone-outline'), solicitante ('account-outline'), liberar ('account-remove-outline'), fechar ('lock-outline'),
    // excluir ('delete-outline'), enviar ('send') e atualizar ('refresh') já mapeados acima.
    'inbox-multiple-outline': MdiIcons.inboxMultipleOutline,
    'flag-outline': MdiIcons.flagOutline,
    'account-tie-outline': MdiIcons.accountTieOutline,
    'timer-outline': MdiIcons.timerOutline,
    'tag-edit-outline': MdiIcons.tagEditOutline,
    'account-arrow-right-outline': MdiIcons.accountArrowRightOutline,
    'message-lock-outline': MdiIcons.messageLockOutline,
    'lock-open-variant-outline': MdiIcons.lockOpenVariantOutline,
    'web-box': MdiIcons.webBox,
    // Moderação (DenunciaSheet / ModeracaoFilaView / ModeracaoDetalheDialog): denunciar ('flag-outline'), tela e menu
    // de /moderacao ('shield-check-outline'), autor ('account-outline') e atualizar ('refresh') já mapeados acima.
    'filter-outline': MdiIcons.filterOutline,
    'file-lock': MdiIcons.fileLock,
    // Meus dados (UsuarioView.icone* e UsuarioAba); 'account-cog-outline' também é func_icone/menu_icone de /usuario.
    'account-cog-outline': MdiIcons.accountCogOutline,
    'card-account-details-outline': MdiIcons.cardAccountDetailsOutline,
    'lock-reset': MdiIcons.lockReset,
    'cog-outline': MdiIcons.cogOutline,
    'crown-outline': MdiIcons.crownOutline,
    'identifier': MdiIcons.identifier,
    'lock-plus-outline': MdiIcons.lockPlusOutline,
    'content-save-outline': MdiIcons.contentSaveOutline,
    'undo': MdiIcons.undo,
    'information-outline': MdiIcons.informationOutline,
    'email-fast-outline': MdiIcons.emailFastOutline,
    // Grupos de leitura (GrupoLeituraView.icone*, GrupoLeituraAba e as abas de participantes, agenda e atividades);
    // 'book-account-outline' também é func_icone/menu_icone de /grupo-leitura. Participantes
    // ('account-multiple-outline', 'account-plus-outline', 'account-remove-outline', 'account-search-outline'),
    // dono ('account-star-outline'), lembrete ('bell-outline'), hora ('clock-outline'), livro ('book-open-variant'),
    // música ('music-note'), oração ('hands-pray'), adicionar ('plus'), editar ('pencil-outline'), excluir
    // ('delete-outline'), ações ('dots-vertical') e atualizar ('refresh') já mapeados acima.
    'book-account-outline': MdiIcons.bookAccountOutline,
    'calendar-month-outline': MdiIcons.calendarMonthOutline,
    // Agenda da comunidade (ComunidadeEventoView.icone*, card "Próximos eventos").
    'calendar-plus': MdiIcons.calendarPlus,
    'calendar-remove-outline': MdiIcons.calendarRemoveOutline,
    'calendar-edit': MdiIcons.calendarEdit,
    'calendar-refresh': MdiIcons.calendarRefresh,
    'calendar-export': MdiIcons.calendarExport,
    'calendar-star': MdiIcons.calendarStar,
    'bell-ring-outline': MdiIcons.bellRingOutline,
    'share-variant-outline': MdiIcons.shareVariantOutline,
    'clipboard-check-outline': MdiIcons.clipboardCheckOutline,
    'help-circle-outline': MdiIcons.helpCircleOutline,
    // Arquivos dos eventos (EventoArquivosSecao.icone*) e imagens da comunidade (ComunidadeImagensSecao.icone*).
    'image-plus': MdiIcons.imagePlus,
    'file-pdf-box': MdiIcons.filePdfBox,
    'star': MdiIcons.star,
    // Foto do perfil (UsuarioView.iconeFoto / iconeEscolherFoto; 'camera-outline' e 'delete-outline' acima).
    'image-outline': MdiIcons.imageOutline,
    'calendar-clock-outline': MdiIcons.calendarClockOutline,
    'calendar-blank-outline': MdiIcons.calendarBlankOutline,
    'format-list-checks': MdiIcons.formatListChecks,
    'checkbox-marked-circle-outline': MdiIcons.checkboxMarkedCircleOutline,
    'checkbox-blank-circle-outline': MdiIcons.checkboxBlankCircleOutline,
    'exit-run': MdiIcons.exitRun,
    // Agenda do grupo de leitura: repetição e fim da repetição (GrupoLeituraAgendaView.iconeRepeticao /
    // iconeFimRepeticao); lembrete ('bell-outline') já mapeado.
    'repeat': MdiIcons.repeat,
    'calendar-end': MdiIcons.calendarEnd,
    // Tela "Histórico de leitura" (HistoricoLeituraView): 'book-clock-outline' também é func_icone/menu_icone de
    // /historico-leitura; filtro "Todos", continuar leitura, grupo de hoje e grupo sem data. Versão
    // ('book-multiple'), concluído ('check-circle'), em andamento ('progress-check'), versículos lidos
    // ('format-list-checks'), outros dias ('calendar-blank-outline'), abrir ('chevron-right') e atualizar
    // ('refresh') já mapeados acima.
    'book-clock-outline': MdiIcons.bookClockOutline,
    'format-list-bulleted': MdiIcons.formatListBulleted,
    'book-arrow-right-outline': MdiIcons.bookArrowRightOutline,
    'calendar-today': MdiIcons.calendarToday,
    'calendar-question': MdiIcons.calendarQuestion,
    // Telas "Minhas anotações" (MinhasAnotacoesView; 'note-text-outline' também é menu_icone de /minhas-anotacoes)
    // e "Buscar na Bíblia" (BuscaBibliaView; 'text-search' também é menu_icone de /busca-biblia): os demais ícones já
    // estão mapeados acima.
    'note-text-outline': MdiIcons.noteTextOutline,
    // Card "Marcações do texto" da Dashboard (MarcacoesResumoView).
    'marker': MdiIcons.marker,
    // ...
  };
}
