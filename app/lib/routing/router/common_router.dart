import 'dart:async';

import '../../config/app_config.dart';
import '../../config/compartilhamento.dart';

import 'package:go_router/go_router.dart';

import '../../config/dependencies.dart';
import '../../features/access/loggof/ui/loggof_view.dart';
import '../../features/access/loggof/ui/loggof_viewmodel.dart';
import '../../features/bloqueio/use_case/bloqueio_usecase.dart';
import '../../features/dashboard/repository/dashboard_repository.dart';
import '../../features/dashboard/ui/dashboard_view.dart';
import '../../features/dashboard/ui/dashboard_viewmodel.dart';
import '../../features/dashboard/use_case/dashboard_usecase.dart';
import '../../config/anotacao_leitura.dart';
import '../../config/marca_texto.dart';
import '../../features/anotacoes/use_case/minhas_anotacoes_usecase.dart';
import '../../features/biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import '../../features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import '../../features/biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../../features/dashboard/widgets/anotacoes/ui/anotacoes_resumo_viewmodel.dart';
import '../../features/dashboard/widgets/eventos/ui/proximos_eventos_viewmodel.dart';
import '../../features/dashboard/widgets/historico_leitura/ui/historico_resumo_viewmodel.dart';
import '../../features/dashboard/widgets/marcacoes/ui/marcacoes_resumo_viewmodel.dart';
import '../../features/dashboard/widgets/marcacoes/use_case/marcacoes_resumo_usecase.dart';
import '../../features/dashboard/widgets/musica/repository/musica_repository.dart';
import '../../features/dashboard/widgets/musica/ui/musica_viewmodel.dart';
import '../../features/dashboard/widgets/musica/use_case/musica_usecase.dart';
import '../../features/dashboard/widgets/oracao/repository/oracao_repository.dart';
import '../../features/dashboard/widgets/oracao/ui/oracao_viewmodel.dart';
import '../../features/dashboard/widgets/oracao/use_case/oracao_usecase.dart';
import '../../features/dashboard/widgets/versiculo/repository/versiculo_repository.dart';
import '../../features/dashboard/widgets/versiculo/ui/versiculo_viewmodel.dart';
import '../../features/dashboard/widgets/versiculo/use_case/versiculo_usecase.dart';
import '../../features/dashboard/widgets/versiculo_reacao/repository/versiculo_reacao_repository.dart';
import '../../features/dashboard/widgets/versiculo_reacao/use_case/versiculo_reacao_usecase.dart';
import '../../features/historico_leitura/repository/historico_leitura_repository.dart';
import '../../features/historico_leitura/use_case/historico_leitura_usecase.dart';
import '../../features/plano/use_case/plano_usecase.dart';
import '../routes.dart';
import 'comunidade_router.dart';
import 'route_once.dart';

abstract final class CommonRouter {
  static List<GoRoute> get routes => [
    GoRoute(
      path: Routes.dashboard,
      // RouteOnce: a dashboard fica por baixo das telas abertas pelo menu; sem ele cada navegação recriaria os
      // viewmodels e refaria as chamadas (oração, versículo, reação, música, menu e não lidas).
      builder: (context, state) => RouteOnce(create: _dashboard),
    ),
    GoRoute(
      path: Routes.loggof,
      builder: (context, state) {
        // A leitura offline continua liberada depois de sair (texto, progresso e marcações ficam no aparelho); os
        // dados dele só são apagados quando outro usuário entra no aparelho (AccessRouter).
        final viewModel = LoggofViewmodel(
          aoSair: () {
            locator<BloqueioUseCase>().aoSairDaConta();
            locator<PlanoUseCase>().limpar();
          },
        );
        return LoggofView(viewModel: viewModel);
      },
    ),
  ];

  static DashboardView _dashboard() {
    // O plano do usuário, para os limites conferidos no aparelho (versões offline, anotações e marca-texto).
    unawaited(locator<PlanoUseCase>().carregarVigente());
    final viewModel = DashboardViewmodel(
      dashboardUseCase: DashboardUseCase(dashboardRepository: locator<DashboardRepository>()),
    );
    // Widgets da dashboard: cada card tem o próprio viewmodel.
    final oracaoViewModel = OracaoViewmodel(
      oracaoUseCase: OracaoUseCase(
        oracaoRepository: locator<OracaoRepository>(),
        compartilhamento: const CompartilhamentoSistema(),
      ),
    );
    final versiculoViewModel = VersiculoViewmodel(
      versiculoUseCase: VersiculoUseCase(
        versiculoRepository: locator<VersiculoRepository>(),
        compartilhamento: const CompartilhamentoSistema(),
        // Versão escolhida na leitura: o card sorteia só nela, se for do idioma do app.
        versaoSelecionada: () => locator<AppConfig>().versaoId,
      ),
      versiculoReacaoUseCase: VersiculoReacaoUseCase(versiculoReacaoRepository: locator<VersiculoReacaoRepository>()),
    );
    final musicaViewModel = MusicaViewmodel(
      musicaUseCase: MusicaUseCase(
        musicaRepository: locator<MusicaRepository>(),
        compartilhamento: const CompartilhamentoSistema(),
      ),
    );
    // Mesmas regras da tela do histórico (versão escolhida na leitura).
    final historicoViewModel = HistoricoResumoViewmodel(
      historicoLeituraUseCase: HistoricoLeituraUseCase(
        historicoLeituraRepository: locator<HistoricoLeituraRepository>(),
        bibliaLeituraUseCase: BibliaLeituraUseCase(
          bibliaLeituraRepository: locator<BibliaLeituraRepository>(),
          versaoPreferencia: locator<AppConfig>(),
          idiomaPreferencia: locator<AppConfig>(),
        ),
      ),
    );
    // Mesmas regras da tela "Minhas anotações" (sincroniza e lista as anotações do aparelho).
    final anotacoesViewModel = AnotacoesResumoViewmodel(
      minhasAnotacoesUseCase: MinhasAnotacoesUseCase(
        anotacaoArmazenamento: locator<AnotacaoArmazenamento>(),
        bibliaLeituraRepository: locator<BibliaLeituraRepository>(),
        sincronizacao: locator<MarcacaoSincronizacao>(),
      ),
    );
    // Marca-texto da leitura (o do aparelho, sincronizado com a conta).
    final marcacoesViewModel = MarcacoesResumoViewmodel(
      marcacoesResumoUseCase: MarcacoesResumoUseCase(
        marcaTextoArmazenamento: locator<MarcaTextoArmazenamento>(),
        bibliaLeituraRepository: locator<BibliaLeituraRepository>(),
        sincronizacao: locator<MarcacaoSincronizacao>(),
      ),
    );
    // Próximas datas da agenda das comunidades.
    final eventosViewModel = ProximosEventosViewmodel(comunidadeEventoUseCase: ComunidadeRouter.eventoUseCase());
    return DashboardView(
      viewModel: viewModel,
      oracaoViewModel: oracaoViewModel,
      versiculoViewModel: versiculoViewModel,
      musicaViewModel: musicaViewModel,
      historicoViewModel: historicoViewModel,
      anotacoesViewModel: anotacoesViewModel,
      marcacoesViewModel: marcacoesViewModel,
      eventosViewModel: eventosViewModel,
    );
  }
}
