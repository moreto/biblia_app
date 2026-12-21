import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../config/agenda_dispositivo.dart';
import '../../config/compartilhamento.dart';
import '../../config/seletor_arquivo.dart';

import '../../config/dependencies.dart';
import '../../features/comunidade/comunidade/repository/comunidade_repository.dart';
import '../../features/comunidade/comunidade/ui/comunidade_view.dart';
import '../../features/comunidade/comunidade/ui/comunidade_viewmodel.dart';
import '../../features/comunidade/comunidade/use_case/comunidade_usecase.dart';
import '../../features/comunidade/comunidade_contato/repository/comunidade_contato_repository.dart';
import '../../features/comunidade/comunidade_contato/ui/comunidade_contato_viewmodel.dart';
import '../../features/comunidade/comunidade_contato/use_case/comunidade_contato_usecase.dart';
import '../../features/comunidade/comunidade_humanograma/repository/comunidade_humanograma_repository.dart';
import '../../features/comunidade/comunidade_humanograma/ui/comunidade_humanograma_viewmodel.dart';
import '../../features/comunidade/comunidade_humanograma/use_case/comunidade_humanograma_usecase.dart';
import '../../features/comunidade/comunidade_lista/repository/comunidade_lista_repository.dart';
import '../../features/comunidade/comunidade_lista/ui/comunidade_lista_view.dart';
import '../../features/comunidade/comunidade_lista/ui/comunidade_lista_viewmodel.dart';
import '../../features/comunidade/comunidade_lista/use_case/comunidade_lista_usecase.dart';
import '../../features/comunidade/comunidade/ui/comunidade_selecao.dart';
import '../../features/comunidade/comunidade_participo/ui/comunidade_participo_view.dart';
import '../../features/comunidade/comunidade_participo/ui/comunidade_participo_viewmodel.dart';
import '../../features/comunidade/comunidade_participo/use_case/comunidade_participo_usecase.dart';
import '../../features/comunidade/comunidade_usuario/repository/comunidade_usuario_repository.dart';
import '../../features/comunidade/comunidade_usuario/ui/comunidade_usuario_viewmodel.dart';
import '../../features/comunidade/comunidade_usuario/use_case/comunidade_usuario_usecase.dart';
import '../../features/comunidade/comunidade_endereco/repository/comunidade_endereco_repository.dart';
import '../../features/comunidade/comunidade_endereco/ui/comunidade_endereco_viewmodel.dart';
import '../../features/comunidade/comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import '../../features/comunidade/comunidade_evento/repository/comunidade_evento_repository.dart';
import '../../features/comunidade/comunidade_evento/ui/comunidade_evento_aba_viewmodel.dart';
import '../../features/comunidade/comunidade_evento/ui/comunidade_evento_view.dart';
import '../../features/comunidade/comunidade_evento/ui/comunidade_evento_viewmodel.dart';
import '../../features/comunidade/comunidade_evento/use_case/comunidade_evento_usecase.dart';
import '../../features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository.dart';
import '../../features/comunidade/comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import '../../features/comunidade/comunidade_imagem/use_case/comunidade_imagem_usecase.dart';
import '../routes.dart';
import 'moderacao_router.dart';
import 'plano_router.dart';
import 'route_once.dart';

class ComunidadeRouter {
  static Set<GoRoute> get routes => {
    GoRoute(
      path: Routes.comunidade,
      builder: (context, state) {
        final comunidadeUseCase = ComunidadeUseCase(comunidadeRepository: locator<ComunidadeRepository>());
        final viewModel = ComunidadeViewmodel(comunidadeUseCase: comunidadeUseCase);
        // As abas compartilham a comunidade escolhida.
        final selecao = ComunidadeSelecao();
        final enderecoViewModel = ComunidadeEnderecoViewmodel(
          comunidadeEnderecoUseCase: ComunidadeEnderecoUseCase(
            comunidadeEnderecoRepository: locator<ComunidadeEnderecoRepository>(),
            comunidadeUseCase: comunidadeUseCase,
          ),
          selecao: selecao,
        );
        final contatoViewModel = ComunidadeContatoViewmodel(
          comunidadeContatoUseCase: ComunidadeContatoUseCase(
            comunidadeContatoRepository: locator<ComunidadeContatoRepository>(),
            comunidadeUseCase: comunidadeUseCase,
          ),
          selecao: selecao,
        );
        final humanogramaViewModel = ComunidadeHumanogramaViewmodel(
          comunidadeHumanogramaUseCase: ComunidadeHumanogramaUseCase(
            comunidadeHumanogramaRepository: locator<ComunidadeHumanogramaRepository>(),
            comunidadeUseCase: comunidadeUseCase,
          ),
          selecao: selecao,
        );
        final usuarioViewModel = ComunidadeUsuarioViewmodel(
          comunidadeUsuarioUseCase: ComunidadeUsuarioUseCase(
            comunidadeUsuarioRepository: locator<ComunidadeUsuarioRepository>(),
            comunidadeUseCase: comunidadeUseCase,
          ),
          selecao: selecao,
        );
        // Aba "Eventos": a agenda da comunidade escolhida (a mesma seleção das outras abas).
        final eventoAbaViewModel = ComunidadeEventoAbaViewmodel(
          selecao: selecao,
          abrirLink: PlanoRouter.abrirLink,
          criar: (comuId, nome) =>
              ComunidadeEventoViewmodel(comunidadeEventoUseCase: eventoUseCase(), comuId: comuId, comuNome: nome),
        );
        return ComunidadeView(
          viewModel: viewModel,
          eventoAbaViewModel: eventoAbaViewModel,
          enderecoViewModel: enderecoViewModel,
          contatoViewModel: contatoViewModel,
          humanogramaViewModel: humanogramaViewModel,
          usuarioViewModel: usuarioViewModel,
          criarImagens: imagens,
        );
      },
    ),
    GoRoute(
      path: Routes.comunidadeLista,
      builder: (context, state) => ComunidadeListaView(
        viewModel: ComunidadeListaViewmodel(
          comunidadeListaUseCase: ComunidadeListaUseCase(
            comunidadeListaRepository: locator<ComunidadeListaRepository>(),
          ),
        ),
        denunciaViewModel: ModeracaoRouter.denuncia(),
        criarImagens: imagens,
      ),
    ),
    GoRoute(
      path: Routes.comunidadeParticipo,
      builder: (context, state) => ComunidadeParticipoView(
        viewModel: ComunidadeParticipoViewmodel(
          comunidadeParticipoUseCase: ComunidadeParticipoUseCase(
            comunidadeListaRepository: locator<ComunidadeListaRepository>(),
          ),
          // Detalhe igual ao de "Encontrar comunidades", sem o filtro de estados.
          detalhe: ComunidadeListaViewmodel(
            comunidadeListaUseCase: ComunidadeListaUseCase(
              comunidadeListaRepository: locator<ComunidadeListaRepository>(),
            ),
            carregarEstados: false,
          ),
        ),
        denunciaViewModel: ModeracaoRouter.denuncia(),
        criarImagens: imagens,
      ),
    ),
    GoRoute(
      path: '${Routes.comunidadeEventos}/:comuId',
      builder: (context, state) {
        final comuId = int.tryParse(state.pathParameters['comuId'] ?? '') ?? 0;
        final nome = state.uri.queryParameters['nome'];
        return RouteOnce(
          key: ValueKey(comuId),
          create: () => ComunidadeEventoView(
            viewModel: ComunidadeEventoViewmodel(
              comunidadeEventoUseCase: eventoUseCase(),
              comuId: comuId,
              comuNome: nome == null || nome.isEmpty ? null : nome,
            ),
            abrirLink: PlanoRouter.abrirLink,
          ),
        );
      },
    ),
  };

  /// Estado das imagens de uma comunidade (detalhe e menu de "Minhas comunidades").
  static ComunidadeImagemViewmodel imagens(int comuId) => ComunidadeImagemViewmodel(
    comunidadeImagemUseCase: ComunidadeImagemUseCase(
      comunidadeImagemRepository: locator<ComunidadeImagemRepository>(),
      seletorArquivo: locator<SeletorArquivo>(),
    ),
    comuId: comuId,
  );

  /// Regras da agenda da comunidade (tela de eventos e card "Próximos eventos" da Dashboard).
  static ComunidadeEventoUseCase eventoUseCase() => ComunidadeEventoUseCase(
    comunidadeEventoRepository: locator<ComunidadeEventoRepository>(),
    agendaDispositivo: locator<AgendaDispositivo>(),
    compartilhamento: const CompartilhamentoSistema(),
    comunidadeEnderecoRepository: locator<ComunidadeEnderecoRepository>(),
    seletorArquivo: locator<SeletorArquivo>(),
  );
}
