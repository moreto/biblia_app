import 'dart:async';

import 'package:commons/commons.dart';
import 'package:get_it/get_it.dart';

import '../data/local/banco_local.dart';
import '../data/local/conectividade.dart';
import '../data/local/leitura_local_store.dart';
import '../features/biblia/biblia_leitura/offline/biblia_leitura_repository_offline.dart';
import '../features/biblia/biblia_leitura/offline/leitura_offline_repository.dart';
import '../features/biblia/biblia_leitura/offline/leitura_sincronizacao.dart';
import '../features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import '../features/biblia/biblia_leitura/repository/leitura_marcacao_repository.dart';
import '../features/biblia/busca_biblia/repository/busca_biblia_repository.dart';
import 'acesso_offline.dart';
import 'anotacao_leitura.dart';
import 'marca_texto.dart';
import '../features/biblia/biblia_leitura/offline/versiculo_indicacao_repository_offline.dart';
import '../features/biblia/biblia_leitura/offline/versiculo_reacao_repository_offline.dart';

import '../features/access/apresentacao/repository/apresentacao_repository_impl.dart';
import '../features/access/apresentacao/use_case/apresentacao_usecase.dart';
import '../features/access/configuracao_app/repository/configuracao_app_repository.dart';
import '../features/access/configuracao_app/repository/configuracao_app_repository_impl.dart';
import '../features/access/home/repository/home_repository.dart';
import '../features/access/home/repository/home_repository_impl.dart';
import '../features/access/home/widgets/funcionalidade/repository/funcionalidade_repository.dart';
import '../features/access/home/widgets/funcionalidade/repository/funcionalidade_repository_impl.dart';
import '../features/access/login/repository/login_repository.dart';
import '../features/access/login/repository/login_repository_impl.dart';
import '../features/access/login/use_case/fundo_login.dart';
import '../features/access/registro/repository/registro_repository.dart';
import '../features/access/registro/repository/registro_repository_impl.dart';
import '../features/admin/configuracao/repository/configuracao_repository.dart';
import '../features/admin/configuracao/repository/configuracao_repository_impl.dart';
import '../features/admin/log/repository/log_repository.dart';
import '../features/admin/log/repository/log_repository_impl.dart';
import '../features/admin/menu/repository/menu_repository.dart';
import '../features/admin/menu/repository/menu_repository_impl.dart';
import '../features/admin/notificacao/repository/notificacao_repository.dart';
import '../features/admin/notificacao/repository/notificacao_repository_impl.dart';
import '../features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import '../features/biblia/biblia_leitura/repository/biblia_leitura_repository_impl.dart';
import '../features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_repository.dart';
import '../features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_repository_impl.dart';
import '../features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_usuario_repository.dart';
import '../features/biblia/biblia_leitura/versiculo_indicacao/repository/versiculo_indicacao_usuario_repository_impl.dart';
import '../features/biblia/renomado/repository/renomado_repository.dart';
import '../features/biblia/renomado/repository/renomado_repository_impl.dart';
import '../features/biblia/versiculo_indicado/repository/versiculo_indicado_repository.dart';
import '../features/biblia/versiculo_indicado/repository/versiculo_indicado_repository_impl.dart';
import '../features/biblia/versiculo_renomado/repository/versiculo_renomado_repository.dart';
import '../features/biblia/versiculo_renomado/repository/versiculo_renomado_repository_impl.dart';
import '../features/comunidade/comunidade/repository/comunidade_repository.dart';
import '../features/comunidade/comunidade/repository/comunidade_repository_impl.dart';
import '../features/comunidade/comunidade_contato/repository/comunidade_contato_repository.dart';
import '../features/comunidade/comunidade_contato/repository/comunidade_contato_repository_impl.dart';
import '../features/comunidade/comunidade_humanograma/repository/comunidade_humanograma_repository.dart';
import '../features/comunidade/comunidade_humanograma/repository/comunidade_humanograma_repository_impl.dart';
import '../features/comunidade/comunidade_endereco/repository/comunidade_endereco_repository.dart';
import '../features/comunidade/comunidade_lista/repository/comunidade_lista_repository.dart';
import '../features/comunidade/comunidade_lista/repository/comunidade_lista_repository_impl.dart';
import '../features/comunidade/comunidade_usuario/repository/comunidade_usuario_repository.dart';
import '../features/comunidade/comunidade_usuario/repository/comunidade_usuario_repository_impl.dart';
import '../features/comunidade/comunidade_endereco/repository/comunidade_endereco_repository_impl.dart';
import '../features/comunidade/comunidade_evento/repository/comunidade_evento_repository.dart';
import '../features/comunidade/comunidade_evento/repository/comunidade_evento_repository_impl.dart';
import '../features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository.dart';
import '../features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository_impl.dart';
import '../features/dashboard/repository/dashboard_repository.dart';
import '../features/dicionario/repository/dicionario_repository.dart';
import '../features/dicionario/repository/dicionario_repository_impl.dart';
import '../features/fale_conosco/repository/fale_conosco_repository.dart';
import '../features/fale_conosco/repository/fale_conosco_repository_impl.dart';
import '../features/fale_conosco_atendimento/repository/fale_conosco_atendimento_repository.dart';
import '../features/fale_conosco_atendimento/repository/fale_conosco_atendimento_repository_impl.dart';
import '../features/moderacao/denuncia/repository/denuncia_repository.dart';
import '../features/moderacao/denuncia/repository/denuncia_repository_impl.dart';
import '../features/moderacao/compartilhamento/repository/moderacao_texto_repository.dart';
import '../features/moderacao/compartilhamento/repository/moderacao_texto_repository_impl.dart';
import '../features/moderacao/moderacao_fila/repository/moderacao_fila_repository.dart';
import '../features/moderacao/moderacao_fila/repository/moderacao_fila_repository_impl.dart';
import '../features/grupo_leitura/grupo_leitura/repository/grupo_leitura_repository.dart';
import '../features/grupo_leitura/grupo_leitura/repository/grupo_leitura_repository_impl.dart';
import '../features/grupo_leitura/grupo_leitura_agenda/repository/grupo_leitura_agenda_repository.dart';
import '../features/grupo_leitura/grupo_leitura_agenda/repository/grupo_leitura_agenda_repository_impl.dart';
import '../features/grupo_leitura/grupo_leitura_atividade/repository/grupo_leitura_atividade_repository.dart';
import '../features/grupo_leitura/grupo_leitura_atividade/repository/grupo_leitura_atividade_repository_impl.dart';
import '../features/grupo_leitura/grupo_leitura_participante/repository/grupo_leitura_participante_repository.dart';
import '../features/grupo_leitura/grupo_leitura_participante/repository/grupo_leitura_participante_repository_impl.dart';
import '../features/historico_leitura/repository/historico_leitura_repository.dart';
import '../features/historico_leitura/repository/historico_leitura_repository_impl.dart';
import '../features/lgpd/usuario_consentimento/repository/usuario_consentimento_repository.dart';
import '../features/lgpd/usuario_consentimento/repository/usuario_consentimento_repository_impl.dart';
import '../features/mensagem/mensagem_envio/repository/mensagem_envio_repository.dart';
import '../features/mensagem/mensagem_envio/repository/mensagem_envio_repository_impl.dart';
import '../features/mensagem/mensagem_lista/repository/mensagem_lista_repository.dart';
import '../features/mensagem/mensagem_lista/repository/mensagem_lista_repository_impl.dart';
import '../features/dashboard/repository/dashboard_repository_impl.dart';
import '../features/usuario/repository/usuario_repository.dart';
import '../features/usuario/repository/usuario_repository_impl.dart';
import '../features/dashboard/widgets/musica/repository/musica_repository.dart';
import '../features/dashboard/widgets/musica/repository/musica_repository_impl.dart';
import '../features/dashboard/widgets/oracao/repository/oracao_repository.dart';
import '../features/dashboard/widgets/oracao/repository/oracao_repository_impl.dart';
import '../features/dashboard/widgets/versiculo/repository/versiculo_repository.dart';
import '../features/dashboard/widgets/versiculo/repository/versiculo_repository_impl.dart';
import '../features/dashboard/widgets/versiculo_reacao/repository/versiculo_reacao_repository.dart';
import '../features/dashboard/widgets/versiculo_reacao/repository/versiculo_reacao_repository_impl.dart';
import '../features/bloqueio/use_case/bloqueio_usecase.dart';
import '../features/plano/loja/loja_assinaturas.dart';
import '../features/plano/loja/loja_assinaturas_impl.dart';
import '../features/plano/repository/plano_repository.dart';
import '../features/plano/repository/plano_repository_impl.dart';
import '../features/plano/use_case/plano_usecase.dart';
import 'app_config.dart';
import 'biometria.dart';
import 'idioma_usuario.dart';
import 'bloqueio.dart';
import 'agenda_dispositivo.dart';
import 'aviso_atualizacao.dart';
import 'lembrete_leitura.dart';
import 'usuario_session.dart';
import 'seletor_arquivo.dart';

final GetIt locator = GetIt.instance;

/// `instanceName` dos repositories de oração, música e versículo que usam as rotas públicas (home, sem login).
const kSorteioPublico = 'sorteioPublico';

void configDependencies() {
  // o idioma do app vai para a API (header x-idioma e configuração do usuário) para os e-mails e mensagens
  locator.registerLazySingleton<IdiomaUsuario>(() => IdiomaUsuario(usuarioRepository: locator<UsuarioRepository>()));
  locator.registerLazySingleton<AppConfig>(
    () => AppConfig()..aoMudarIdioma = (locale) => unawaited(locator<IdiomaUsuario>().atualizar(locale)),
  );
  locator.registerLazySingleton<LembreteLeitura>(() => LembreteLeituraNotificacao());
  // biometria: entrar sem a senha e desbloquear o app ao voltar do fundo (a preferência fica só neste aparelho)
  locator.registerLazySingleton<Bloqueio>(() => Bloqueio());
  locator.registerLazySingleton<Biometria>(() => BiometriaLocal());
  locator.registerLazySingleton<BloqueioUseCase>(
    () => BloqueioUseCase(
      bloqueio: locator<Bloqueio>(),
      biometria: locator<Biometria>(),
      email: () => UsuarioSession.instance.usuarioDetalhe?.usuaEmail,
    ),
  );
  // Versão nova na loja (Google Play): a faixa de aviso no topo do app.
  locator.registerLazySingleton<AtualizacaoLoja>(() => AtualizacaoPlayStore());
  locator.registerLazySingleton<ConfiguracaoAppRepository>(() => ConfiguracaoAppRepositoryImpl());
  locator.registerLazySingleton<HomeRepository>(() => HomeRepositoryImpl());
  // Singleton: o roteador consulta `pendente` a cada navegação; `carregar` roda no main, antes do runApp.
  locator.registerLazySingleton<ApresentacaoUseCase>(
    () => ApresentacaoUseCase(
      apresentacaoRepository: ApresentacaoRepositoryImpl(),
      temaPreferencia: locator<AppConfig>(),
    ),
  );
  locator.registerLazySingleton<FuncionalidadeRepository>(() => FuncionalidadeRepositoryImpl());
  locator.registerLazySingleton<LoginRepository>(() => LoginRepositoryImpl());
  // Fundo do login: sorteado e baixado durante o splash (main), usado quando o login abre.
  locator.registerLazySingleton<FundoLogin>(() => FundoLogin(loginRepository: locator<LoginRepository>()));
  locator.registerLazySingleton<RegistroRepository>(() => RegistroRepositoryImpl());
  locator.registerLazySingleton<DashboardRepository>(() => DashboardRepositoryImpl());
  locator.registerLazySingleton<NotificacaoRepository>(() => NotificacaoRepositoryImpl());
  locator.registerLazySingleton<LogRepository>(() => LogRepositoryImpl());
  locator.registerLazySingleton<ConfiguracaoRepository>(() => ConfiguracaoRepositoryImpl());
  locator.registerLazySingleton<MenuRepository>(() => MenuRepositoryImpl());
  locator.registerLazySingleton<OracaoRepository>(() => OracaoRepositoryImpl());
  locator.registerLazySingleton<MusicaRepository>(() => MusicaRepositoryImpl());
  locator.registerLazySingleton<VersiculoRepository>(() => VersiculoRepositoryImpl());
  // Cards da home (sem login): mesmos repositories, apontando para as rotas públicas da API.
  locator.registerLazySingleton<OracaoRepository>(
    () => const OracaoRepositoryImpl(api: ApiCore.oracaoAleatoriaPublica),
    instanceName: kSorteioPublico,
  );
  locator.registerLazySingleton<MusicaRepository>(
    () => const MusicaRepositoryImpl(api: ApiCore.musicaAleatoriaPublica),
    instanceName: kSorteioPublico,
  );
  locator.registerLazySingleton<VersiculoRepository>(
    () => const VersiculoRepositoryImpl(api: ApiCore.versiculoAleatorioPublico),
    instanceName: kSorteioPublico,
  );
  _configLeituraOffline();
  locator.registerLazySingleton<VersiculoIndicacaoUsuarioRepository>(() => VersiculoIndicacaoUsuarioRepositoryImpl());
  locator.registerLazySingleton<RenomadoRepository>(() => RenomadoRepositoryImpl());
  locator.registerLazySingleton<VersiculoRenomadoRepository>(() => VersiculoRenomadoRepositoryImpl());
  locator.registerLazySingleton<ComunidadeRepository>(() => ComunidadeRepositoryImpl());
  locator.registerLazySingleton<ComunidadeEnderecoRepository>(() => ComunidadeEnderecoRepositoryImpl());
  locator.registerLazySingleton<ComunidadeEventoRepository>(() => ComunidadeEventoRepositoryImpl());
  locator.registerLazySingleton<ComunidadeImagemRepository>(() => ComunidadeImagemRepositoryImpl());
  locator.registerLazySingleton<AgendaDispositivo>(() => AgendaDispositivoSistema());
  locator.registerLazySingleton<SeletorArquivo>(() => const SeletorArquivoSistema());
  locator.registerLazySingleton<ComunidadeContatoRepository>(() => ComunidadeContatoRepositoryImpl());
  locator.registerLazySingleton<ComunidadeHumanogramaRepository>(() => ComunidadeHumanogramaRepositoryImpl());
  locator.registerLazySingleton<ComunidadeUsuarioRepository>(() => ComunidadeUsuarioRepositoryImpl());
  locator.registerLazySingleton<ComunidadeListaRepository>(() => ComunidadeListaRepositoryImpl());
  locator.registerLazySingleton<VersiculoIndicadoRepository>(() => VersiculoIndicadoRepositoryImpl());
  locator.registerLazySingleton<MensagemListaRepository>(() => MensagemListaRepositoryImpl());
  locator.registerLazySingleton<MensagemEnvioRepository>(() => MensagemEnvioRepositoryImpl());
  locator.registerLazySingleton<DicionarioRepository>(() => DicionarioRepositoryImpl());
  locator.registerLazySingleton<BuscaBibliaRepository>(() => BuscaBibliaRepositoryImpl());
  locator.registerLazySingleton<UsuarioConsentimentoRepository>(() => UsuarioConsentimentoRepositoryImpl());
  locator.registerLazySingleton<FaleConoscoRepository>(() => FaleConoscoRepositoryImpl());
  locator.registerLazySingleton<FaleConoscoAtendimentoRepository>(() => FaleConoscoAtendimentoRepositoryImpl());
  locator.registerLazySingleton<DenunciaRepository>(() => DenunciaRepositoryImpl());
  locator.registerLazySingleton<ModeracaoTextoRepository>(() => ModeracaoTextoRepositoryImpl());
  locator.registerLazySingleton<ModeracaoFilaRepository>(() => ModeracaoFilaRepositoryImpl());
  locator.registerLazySingleton<UsuarioRepository>(() => UsuarioRepositoryImpl());
  locator.registerLazySingleton<GrupoLeituraRepository>(() => GrupoLeituraRepositoryImpl());
  locator.registerLazySingleton<GrupoLeituraParticipanteRepository>(() => GrupoLeituraParticipanteRepositoryImpl());
  locator.registerLazySingleton<GrupoLeituraAgendaRepository>(() => GrupoLeituraAgendaRepositoryImpl());
  locator.registerLazySingleton<GrupoLeituraAtividadeRepository>(() => GrupoLeituraAtividadeRepositoryImpl());
  // Planos e assinaturas: um só use case para o app (as compras da loja chegam com qualquer tela aberta; o `main`
  // chama `iniciar`).
  locator.registerLazySingleton<PlanoRepository>(() => const PlanoRepositoryImpl());
  locator.registerLazySingleton<LojaAssinaturas>(() => LojaAssinaturasImpl());
  locator.registerLazySingleton<PlanoUseCase>(
    () => PlanoUseCase(
      planoRepository: locator<PlanoRepository>(),
      loja: locator<LojaAssinaturas>(),
      logado: () => AuthSession.instance.isLogged,
    ),
  );
  // Usa o repository da leitura registrado em _configLeituraOffline, para funcionar também sem conexão.
  locator.registerLazySingleton<HistoricoLeituraRepository>(
    () => HistoricoLeituraRepositoryImpl(leitura: locator<BibliaLeituraRepository>()),
  );
}

/// Usuário dono dos dados da leitura: o da sessão ou, na leitura offline sem login, o guardado no aparelho.
int? _usuarioDaLeitura() => locator<AcessoOffline>().usuaId;

/// A API só é chamada com sessão: na leitura offline sem login, só o aparelho.
bool _comSessao() => AuthSession.instance.isLogged;

/// Leitura da Bíblia sem conexão: banco local, conexão, sincronização e os repositories da leitura, que decoram os
/// da API (veja `files/docs/arquitetura.md`, seção "Leitura offline"). A sincronização recebe os repositories da
/// API diretamente, para não gravar de novo no aparelho.
void _configLeituraOffline() {
  locator.registerLazySingleton<BancoLocal>(() => BancoLocal());
  locator.registerLazySingleton<LeituraLocalStore>(() => LeituraLocalStore(locator<BancoLocal>()));
  // Testa se a API responde, não só se há rede (Wi-Fi sem internet ou API fora do ar contam como offline).
  locator.registerLazySingleton<Conectividade>(() => ConectividadePlus(testeConexao: testarConexaoApi));
  // Leitura offline sem login: o último usuário que entrou, com uma versão baixada.
  locator.registerLazySingleton<AcessoOffline>(
    () => AcessoOffline(versoesBaixadas: () => locator<LeituraOfflineRepository>().versoesBaixadas()),
  );
  locator.registerLazySingleton<LeituraSincronizacao>(
    () => LeituraSincronizacao(
      store: locator<LeituraLocalStore>(),
      conectividade: locator<Conectividade>(),
      bibliaRemoto: BibliaLeituraRepositoryImpl(),
      reacaoRemoto: VersiculoReacaoRepositoryImpl(),
      indicacaoRemoto: VersiculoIndicacaoRepositoryImpl(),
    ),
  );
  locator.registerLazySingleton<BibliaLeituraRepository>(
    () => BibliaLeituraRepositoryOffline(
      api: BibliaLeituraRepositoryImpl(),
      store: locator<LeituraLocalStore>(),
      conectividade: locator<Conectividade>(),
      sincronizacao: locator<LeituraSincronizacao>(),
      usuarioLogado: _usuarioDaLeitura,
      apiDisponivel: _comSessao,
    ),
  );
  locator.registerLazySingleton<VersiculoReacaoRepository>(
    () => VersiculoReacaoRepositoryOffline(
      api: VersiculoReacaoRepositoryImpl(),
      store: locator<LeituraLocalStore>(),
      conectividade: locator<Conectividade>(),
      sincronizacao: locator<LeituraSincronizacao>(),
      usuarioLogado: _usuarioDaLeitura,
      apiDisponivel: _comSessao,
    ),
  );
  locator.registerLazySingleton<VersiculoIndicacaoRepository>(
    () => VersiculoIndicacaoRepositoryOffline(
      api: VersiculoIndicacaoRepositoryImpl(),
      store: locator<LeituraLocalStore>(),
      conectividade: locator<Conectividade>(),
      sincronizacao: locator<LeituraSincronizacao>(),
      usuarioLogado: _usuarioDaLeitura,
      apiDisponivel: _comSessao,
    ),
  );
  // Marca-texto, anotações e tags: gravados no aparelho e sincronizados com a conta (MarcacaoSincronizacao). A
  // sincronização usa os armazenamentos locais; a leitura, os sincronizados, que marcam a pendência a cada gravação.
  locator.registerLazySingleton<MarcacaoSincronizacao>(
    () => MarcacaoSincronizacao(
      anotacoes: AnotacaoArmazenamentoLocal(),
      marcas: MarcaTextoArmazenamentoLocal(),
      remoto: LeituraMarcacaoRepositoryImpl(),
      conectividade: locator<Conectividade>(),
      pendencias: MarcacaoPendenciasLocal(),
    ),
  );
  locator.registerLazySingleton<AnotacaoArmazenamento>(
    () => AnotacaoArmazenamentoSincronizado(
      local: AnotacaoArmazenamentoLocal(),
      sincronizacao: locator<MarcacaoSincronizacao>(),
    ),
  );
  locator.registerLazySingleton<MarcaTextoArmazenamento>(
    () => MarcaTextoArmazenamentoSincronizado(
      local: MarcaTextoArmazenamentoLocal(),
      sincronizacao: locator<MarcacaoSincronizacao>(),
    ),
  );
  locator.registerLazySingleton<LeituraOfflineRepository>(
    () => LeituraOfflineRepositoryImpl(store: locator<LeituraLocalStore>(), conectividade: locator<Conectividade>()),
  );
}
