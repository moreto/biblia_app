import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/dependencies.dart';
import '../../features/plano/ui/plano_view.dart';
import '../../features/plano/ui/plano_viewmodel.dart';
import '../../features/plano/use_case/plano_usecase.dart';
import '../routes.dart';
import 'route_once.dart';

/// Meu plano (menu App, Configurações e o aviso de limite) e o plano de uma comunidade (menu da comunidade em
/// "Minhas comunidades" e o aviso de limite de membros e liderança).
abstract final class PlanoRouter {
  /// Abre a página de assinaturas da loja (fora do app).
  static Future<void> abrirLink(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  static List<GoRoute> get routes => [
    GoRoute(
      path: Routes.planos,
      builder: (context, state) => RouteOnce(
        create: () => PlanoView(
          viewModel: PlanoViewmodel(planoUseCase: locator<PlanoUseCase>(), abrirLink: abrirLink),
        ),
      ),
    ),
    GoRoute(
      path: '${Routes.planoComunidade}/:comuId',
      builder: (context, state) {
        final comuId = int.tryParse(state.pathParameters['comuId'] ?? '') ?? 0;
        return RouteOnce(
          key: ValueKey(comuId),
          create: () => PlanoView(
            viewModel: PlanoViewmodel(planoUseCase: locator<PlanoUseCase>(), abrirLink: abrirLink, comuId: comuId),
          ),
        );
      },
    ),
  ];
}
