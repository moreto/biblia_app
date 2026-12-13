import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../config/app_config.dart';
import '../../config/dependencies.dart';
import '../../config/lembrete_leitura.dart';
import '../../features/bloqueio/ui/bloqueio_viewmodel.dart';
import '../../features/bloqueio/use_case/bloqueio_usecase.dart';
import '../../features/configuracoes/ui/configuracoes_view.dart';
import '../../features/configuracoes/ui/configuracoes_viewmodel.dart';
import '../../features/configuracoes/use_case/configuracoes_usecase.dart';
import '../../features/usuario/ui/preferencias_aparelho_viewmodel.dart';
import '../../features/usuario/use_case/preferencias_aparelho_usecase.dart';
import '../routes.dart';
import 'route_once.dart';
import 'usuario_router.dart';

abstract final class ConfiguracoesRouter {
  static List<GoRoute> get routes => [
    GoRoute(
      path: Routes.configuracoes,
      // RouteOnce: os viewmodels são criados uma vez (a view os descarta ao sair).
      builder: (context, state) => RouteOnce(
        create: () => ConfiguracoesView(
          viewModel: ConfiguracoesViewmodel(
            configuracoesUseCase: ConfiguracoesUseCase(
              usuarioUseCase: UsuarioRouter.usuarioUseCase(),
              lerVersao: () async {
                final app = await PackageInfo.fromPlatform();
                return (versao: app.version, build: app.buildNumber, instaladoEm: app.installTime);
              },
            ),
          ),
          preferencias: PreferenciasAparelhoViewmodel(
            preferenciasAparelhoUseCase: PreferenciasAparelhoUseCase(
              temaPreferencia: locator<AppConfig>(),
              idiomaPreferencia: locator<AppConfig>(),
              lembretePreferencia: locator<AppConfig>(),
              lembreteLeitura: locator<LembreteLeitura>(),
            ),
          ),
          biometria: BiometriaViewmodel(bloqueioUseCase: locator<BloqueioUseCase>()),
          onApresentacao: () => context.push(Routes.apresentacao),
        ),
      ),
    ),
  ];
}
