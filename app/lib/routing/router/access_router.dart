import 'dart:async';

import 'package:commons/commons.dart';

import '../../config/app_config.dart';
import '../../config/compartilhamento.dart';
import '../../config/idioma_usuario.dart';

import 'package:go_router/go_router.dart';

import '../../config/acesso_offline.dart';
import '../../config/dependencies.dart';
import '../../data/local/leitura_local_store.dart';
import '../../features/access/apresentacao/ui/apresentacao_view.dart';
import '../../features/access/apresentacao/ui/apresentacao_viewmodel.dart';
import '../../features/access/apresentacao/use_case/apresentacao_usecase.dart';
import '../../features/access/configuracao_app/repository/configuracao_app_repository.dart';
import '../../features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import '../../features/access/home/repository/home_repository.dart';
import '../../features/access/home/ui/home_view.dart';
import '../../features/access/home/ui/home_viewmodel.dart';
import '../../features/access/home/use_case/home_usecase.dart';
import '../../features/access/home/widgets/funcionalidade/repository/funcionalidade_repository.dart';
import '../../features/access/home/widgets/funcionalidade/ui/funcionalidade_viewmodel.dart';
import '../../features/access/home/widgets/funcionalidade/use_case/funcionalidade_usecase.dart';
import '../../features/access/login/use_case/fundo_login.dart';
import '../../features/access/login/repository/login_repository.dart';
import '../../features/access/login/ui/login_view.dart';
import '../../features/access/login/ui/login_viewmodel.dart';
import '../../features/access/login/use_case/login_usecase.dart';
import '../../features/access/registro/repository/registro_repository.dart';
import '../../features/access/registro/ui/registro_view.dart';
import '../../features/access/registro/ui/registro_viewmodel.dart';
import '../../features/access/registro/use_case/registro_usecase.dart';
import '../../features/bloqueio/use_case/bloqueio_usecase.dart';
import '../../features/dashboard/widgets/musica/repository/musica_repository.dart';
import '../../features/dashboard/widgets/musica/ui/musica_viewmodel.dart';
import '../../features/dashboard/widgets/musica/use_case/musica_usecase.dart';
import '../../features/dashboard/widgets/oracao/repository/oracao_repository.dart';
import '../../features/dashboard/widgets/oracao/ui/oracao_viewmodel.dart';
import '../../features/dashboard/widgets/oracao/use_case/oracao_usecase.dart';
import '../../features/dashboard/widgets/versiculo/repository/versiculo_repository.dart';
import '../../features/dashboard/widgets/versiculo/ui/versiculo_viewmodel.dart';
import '../../features/dashboard/widgets/versiculo/use_case/versiculo_usecase.dart';
import '../../features/biblia/biblia_leitura/offline/leitura_sincronizacao.dart';
import '../../features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import '../../features/lgpd/usuario_consentimento/repository/usuario_consentimento_repository.dart';
import '../../features/lgpd/usuario_consentimento/use_case/usuario_consentimento_usecase.dart';
import '../routes.dart';

abstract final class AccessRouter {
  /// Depois do login: guarda o usuário para a leitura offline sem login e envia o que ele fez offline. Se outro
  /// usuário era o dono da leitura offline, os dados dele já sincronizados saem do aparelho (as pendências ficam).
  static Future<void> _aoEntrar(int usuaId) async {
    final acesso = locator<AcessoOffline>();
    final anterior = acesso.usuarioGuardado;
    await acesso.lembrar(usuaId);
    if (anterior != null && anterior != usuaId) await locator<LeituraLocalStore>().limparUsuario(anterior);
    locator<LeituraSincronizacao>().agendar();
    locator<MarcacaoSincronizacao>().agendar();
    unawaited(locator<IdiomaUsuario>().aposLogin(locator<AppConfig>().locale));
  }

  static List<GoRoute> get routes => [
    GoRoute(
      path: Routes.apresentacao,
      builder: (context, state) =>
          ApresentacaoView(viewModel: ApresentacaoViewmodel(apresentacaoUseCase: locator<ApresentacaoUseCase>())),
    ),

    GoRoute(
      path: Routes.home,
      builder: (context, state) {
        final viewModel = HomeViewmodel(
          homeUseCase: HomeUseCase(homeRepository: locator<HomeRepository>()),
          acessoOffline: locator<AcessoOffline>(),
        );
        // Widget da home: o card de funcionalidades tem o próprio viewmodel.
        final funcionalidadeViewModel = FuncionalidadeViewmodel(
          funcionalidadeUseCase: FuncionalidadeUseCase(funcionalidadeRepository: locator<FuncionalidadeRepository>()),
        );
        // Cards da dashboard pelas rotas públicas da API; o versículo sem a reação de leitura (exige login).
        final oracaoViewModel = OracaoViewmodel(
          oracaoUseCase: OracaoUseCase(
            oracaoRepository: locator<OracaoRepository>(instanceName: kSorteioPublico),
            compartilhamento: const CompartilhamentoSistema(),
          ),
        );
        final versiculoViewModel = VersiculoViewmodel(
          versiculoUseCase: VersiculoUseCase(
            versiculoRepository: locator<VersiculoRepository>(instanceName: kSorteioPublico),
            compartilhamento: const CompartilhamentoSistema(),
            // Versão escolhida na leitura: o card sorteia só nela, se for do idioma do app.
            versaoSelecionada: () => locator<AppConfig>().versaoId,
          ),
        );
        final musicaViewModel = MusicaViewmodel(
          musicaUseCase: MusicaUseCase(
            musicaRepository: locator<MusicaRepository>(instanceName: kSorteioPublico),
            compartilhamento: const CompartilhamentoSistema(),
            // "Ler na Bíblia" sem login: abre numa versão baixada ou pede o login.
            estaLogado: () => AuthSession.instance.isLogged,
            acessoOffline: locator<AcessoOffline>(),
            versaoPreferencia: locator<AppConfig>(),
          ),
        );
        return HomeView(
          viewModel: viewModel,
          oracaoViewModel: oracaoViewModel,
          versiculoViewModel: versiculoViewModel,
          musicaViewModel: musicaViewModel,
          funcionalidadeViewModel: funcionalidadeViewModel,
        );
      },
    ),

    GoRoute(
      path: Routes.login,
      builder: (context, state) {
        final viewModel = LoginViewmodel(
          loginUseCase: LoginUseCase(
            loginRepository: locator<LoginRepository>(),
            configuracaoAppUseCase: ConfiguracaoAppUseCase(
              configuracaoAppRepository: locator<ConfiguracaoAppRepository>(),
            ),
            aoEntrar: _aoEntrar,
            bloqueioUseCase: locator<BloqueioUseCase>(),
            fundoLogin: locator<FundoLogin>(),
          ),
          usuarioConsentimentoUseCase: UsuarioConsentimentoUseCase(
            usuarioConsentimentoRepository: locator<UsuarioConsentimentoRepository>(),
          ),
        );
        return LoginView(viewModel: viewModel);
      },
    ),

    GoRoute(
      path: Routes.registro,
      builder: (context, state) {
        final viewModel = RegistroViewmodel(
          registroUseCase: RegistroUseCase(
            registroRepository: locator<RegistroRepository>(),
            configuracaoAppUseCase: ConfiguracaoAppUseCase(
              configuracaoAppRepository: locator<ConfiguracaoAppRepository>(),
            ),
          ),
        );
        return RegistroView(viewModel: viewModel);
      },
    ),
  ];
}
