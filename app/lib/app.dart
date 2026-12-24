import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'config/aviso_atualizacao.dart';
import 'config/aviso_conexao.dart';
import 'config/dependencies.dart';
import 'config/nome_app.dart';
import 'config/usuario_session.dart';
import 'data/local/conectividade.dart';
import 'features/access/loggof/ui/loggof_viewmodel.dart';
import 'features/bloqueio/ui/bloqueio_view.dart';
import 'features/bloqueio/use_case/bloqueio_usecase.dart';
import 'features/plano/use_case/plano_usecase.dart';
import 'config/leitura_preferencia.dart';
import 'config/providers.dart';
import 'l10n/app_localizations.dart';
import 'routing/router.dart';
import 'routing/routes.dart';

final _appRouter = router();

/// "Sair da conta" na tela de desbloqueio: sai como no menu e volta à home.
Future<void> _sairDoBloqueio() async {
  LoggofViewmodel(
    aoSair: () {
      locator<BloqueioUseCase>().aoSairDaConta();
      locator<PlanoUseCase>().limpar();
    },
  ).logout();
  _appRouter.go(Routes.home);
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: configProviders(),
      child: Consumer<AppConfig>(
        builder: (context, themeController, child) {
          return MaterialApp.router(
            title: kNomeApp,
            // scrollBehavior: AppCustomScrollBehavior(),
            theme: themeController.tema == TemaApp.creme ? AppTheme.creme : AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeController.mode,
            locale: themeController.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
            routerConfig: _appRouter,
            // Por cima de todas as telas: o aviso de "sem conexão", o de versão nova na loja e, abaixo deles, o bloqueio
            // por biometria.
            builder: (context, child) => AvisoConexao(
              conectividade: locator<Conectividade>(),
              child: AvisoAtualizacao(
                loja: locator<AtualizacaoLoja>(),
                child: BloqueioPortao(
                  bloqueioUseCase: locator<BloqueioUseCase>(),
                  sair: _sairDoBloqueio,
                  email: () =>
                      UsuarioSession.instance.usuarioDetalhe?.usuaEmail ?? locator<BloqueioUseCase>().emailDaBiometria,
                  child: child ?? const SizedBox.shrink(),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
