import 'package:go_router/go_router.dart';

import '../../config/dependencies.dart';
import '../../features/moderacao/denuncia/repository/denuncia_repository.dart';
import '../../features/moderacao/denuncia/ui/denuncia_viewmodel.dart';
import '../../features/moderacao/denuncia/use_case/denuncia_usecase.dart';
import '../../features/moderacao/moderacao_fila/repository/moderacao_fila_repository.dart';
import '../../features/moderacao/moderacao_fila/ui/moderacao_fila_view.dart';
import '../../features/moderacao/moderacao_fila/ui/moderacao_fila_viewmodel.dart';
import '../../features/moderacao/moderacao_fila/use_case/moderacao_fila_usecase.dart';
import '../routes.dart';

class ModeracaoRouter {
  static Set<GoRoute> get routes => {
    GoRoute(
      path: Routes.moderacao,
      builder: (context, state) => ModeracaoFilaView(
        viewModel: ModeracaoFilaViewmodel(
          moderacaoFilaUseCase: ModeracaoFilaUseCase(moderacaoFilaRepository: locator<ModeracaoFilaRepository>()),
        ),
      ),
    ),
  };

  /// Viewmodel da folha de denúncia ([DenunciaViewmodel]) para as telas que mostram conteúdo de outros usuários
  /// (mensagens recebidas, indicações recebidas e comunidades).
  static DenunciaViewmodel denuncia() =>
      DenunciaViewmodel(denunciaUseCase: DenunciaUseCase(denunciaRepository: locator<DenunciaRepository>()));
}
