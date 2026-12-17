import 'package:app/routing/router/common_router.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../config/acesso_offline.dart';
import '../config/dependencies.dart';
import '../features/access/apresentacao/use_case/apresentacao_usecase.dart';
import 'auth_guard.dart';
import 'router/access_router.dart';
import 'router/biblia_router.dart';
import 'router/comunidade_router.dart';
import 'router/dicionario_router.dart';
import 'router/fale_conosco_router.dart';
import 'router/moderacao_router.dart';
import 'router/grupo_leitura_router.dart';
import 'router/lgpd_router.dart';
import 'router/mensagem_router.dart';
import 'router/configuracao_router.dart';
import 'router/configuracoes_router.dart';
import 'router/log_router.dart';
import 'router/menu_router.dart';
import 'router/notificacao_router.dart';
import 'router/usuario_router.dart';
import 'routes.dart';
import 'router/plano_router.dart';

GoRouter router() => GoRouter(
  initialLocation: Routes.home,
  // debugLogDiagnostics: true,
  redirect: (BuildContext context, GoRouterState state) {
    Log.print(state.uri.toString(), title: 'Route', name: kApp);
    return authRedirect(
      path: state.uri.path,
      isLogged: AuthSession.instance.isLogged,
      apresentacaoPendente: locator<ApresentacaoUseCase>().pendente,
      leituraOffline: locator<AcessoOffline>().disponivel,
    );
  },
  // refreshListenable: authRepository,
  routes: [
    ...AccessRouter.routes,
    ...CommonRouter.routes,
    ...LogRouter.routes,
    ...NotificacaoRouter.routes,
    ...ConfiguracaoRouter.routes,
    ...MenuRouter.routes,
    ...BibliaRouter.routes,
    ...ComunidadeRouter.routes,
    ...MensagemRouter.routes,
    ...DicionarioRouter.routes,
    ...LgpdRouter.routes,
    ...FaleConoscoRouter.routes,
    ...ModeracaoRouter.routes,
    ...UsuarioRouter.routes,
    ...ConfiguracoesRouter.routes,
    ...GrupoLeituraRouter.routes,
    ...PlanoRouter.routes,
  ],
);
