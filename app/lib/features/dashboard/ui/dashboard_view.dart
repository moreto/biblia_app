import '../../../config/nome_app.dart';

import 'package:app/config/dialog_sheet.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

import '../../../data/model/menu/menu_model.dart';
import '../use_case/dashboard_usecase.dart';
import '../widgets/anotacoes/ui/anotacoes_resumo_view.dart';
import '../widgets/anotacoes/ui/anotacoes_resumo_viewmodel.dart';
import '../widgets/eventos/ui/proximos_eventos_view.dart';
import '../widgets/eventos/ui/proximos_eventos_viewmodel.dart';
import '../widgets/historico_leitura/ui/historico_resumo_view.dart';
import '../widgets/marcacoes/ui/marcacoes_resumo_view.dart';
import '../widgets/marcacoes/ui/marcacoes_resumo_viewmodel.dart';
import '../widgets/historico_leitura/ui/historico_resumo_viewmodel.dart';
import '../widgets/musica/ui/musica_view.dart';
import '../widgets/musica/ui/musica_viewmodel.dart';
import '../widgets/oracao/ui/oracao_view.dart';
import '../widgets/oracao/ui/oracao_viewmodel.dart';
import '../widgets/versiculo/ui/versiculo_view.dart';
import '../widgets/versiculo/ui/versiculo_viewmodel.dart';
import 'dashboard_cards.dart';
import 'dashboard_viewmodel.dart';
import 'widgets/dashboard_personalizar_form.dart';
import 'widgets/nao_lidas_badge.dart';

import 'package:app/config/theme_mode_button.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({
    super.key,
    required this.viewModel,
    required this.oracaoViewModel,
    required this.versiculoViewModel,
    required this.musicaViewModel,
    required this.historicoViewModel,
    required this.anotacoesViewModel,
    required this.marcacoesViewModel,
    this.eventosViewModel,
  });

  final DashboardViewmodel viewModel;

  // Os cards aparecem na ordem escolhida pelo usuário (Personalizar a Dashboard, botão da barra); sem escolha, na
  // ordem padrão de [DashboardCards.codigos].

  /// Viewmodel do card de oração.
  final OracaoViewmodel oracaoViewModel;

  /// Viewmodel do card de versículo aleatório.
  final VersiculoViewmodel versiculoViewModel;

  /// Viewmodel do card de música aleatória.
  final MusicaViewmodel musicaViewModel;

  /// Viewmodel do card de resumo do histórico de leitura.
  final HistoricoResumoViewmodel historicoViewModel;

  /// Viewmodel do card de resumo das anotações da leitura.
  final AnotacoesResumoViewmodel anotacoesViewModel;

  /// Viewmodel do card de resumo do marca-texto da leitura.
  final MarcacoesResumoViewmodel marcacoesViewModel;

  /// Viewmodel do card "Próximos eventos" (agenda das comunidades); nulo esconde o card.
  final ProximosEventosViewmodel? eventosViewModel;

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  /// Recarrega as mensagens não lidas quando o app volta ao primeiro plano.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.viewModel.menuCommand.addListener(_onResult);
    _lifecycle = AppLifecycleListener(onResume: _atualizar);
  }

  @override
  void didUpdateWidget(covariant DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.viewModel.menuCommand.removeListener(_onResult);
    widget.viewModel.menuCommand.addListener(_onResult);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    widget.viewModel.menuCommand.removeListener(_onResult);
    super.dispose();
  }

  void _atualizarNaoLidas() => widget.viewModel.naoLidasCommand.execute();

  /// Ao retomar o app ou voltar de uma tela: não lidas, histórico de leitura, anotações, marcações e próximos eventos
  /// podem ter mudado.
  void _atualizar() {
    _atualizarNaoLidas();
    widget.historicoViewModel.atualizar();
    widget.anotacoesViewModel.atualizar();
    widget.marcacoesViewModel.atualizar();
    widget.eventosViewModel?.atualizar();
  }

  void _onResult() {
    final command = widget.viewModel.menuCommand;
    if (command.error) {
      var message = kDefaultAppError;
      if (command.result case Error(error: final exception)) {
        if (exception is HandledException) {
          message = exception.message;
        } else if (exception is HttpServiceException) {
          message = exception.message ?? exception.toString();
        } else {
          message = exception.toString();
        }
      }

      DialogBottomSheetWarning(
        dialogWarning: DialogWarning(
          title: AppLocalizations.of(context).translate('error'),
          titleButtonPrimary: AppLocalizations.of(context).translate('ok'),
          isDismissible: false,
          description: AppLocalizations.of(context).translate(message),
          statusDialog: DialogBottomSheetStatus.statusCritical,
          onPressedPrimary: () => context.pop(),
        ),
      ).showModal(context);

      command.clearResult();
    } else if (command.completed) {
      command.clearResult();
    }
  }

  /// A seleção não muda: o item da dashboard ([DashboardUseCase.indiceDashboard]) continua marcado e os outros abrem
  /// o submenu ou a tela deles. Tocar no próprio item da dashboard não faz nada (já está nela).
  void _selectMenu(Menu menu, int index, int indiceDashboard) {
    if (index == indiceDashboard) return;

    final children = menu.children ?? const [];
    if (children.isNotEmpty) {
      _showSubmenu(menu, children);
      return;
    }

    _navigateTo(menu);
  }

  void _showSubmenu(Menu parent, List<Menu> children) {
    DialogSheet.show<void>(
      context,
      titulo: parent.menuNome,
      conteudo: SizedBox(
        height: QuickCard.altura,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: children.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (sheetContext, index) {
            final child = children[index];
            return QuickCard(
              title: child.menuNome,
              icon: _iconFor(child),
              onTap: () {
                Navigator.pop(sheetContext);
                _navigateTo(child);
              },
            );
          },
        ),
      ),
    );
  }

  /// Abre a rota do menu e, ao voltar, recarrega as não lidas e o histórico (a tela aberta pode ter lido ou arquivado
  /// mensagens, ou registrado leitura).
  Future<void> _navigateTo(Menu menu) async {
    final route = menu.menuRota;
    if (route == null || route.isEmpty) {
      final strings = AppLocalizations.of(context);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${strings.translate('rotaNaoDefinida')}: ${menu.menuNome}')));
      return;
    }
    await context.push(route);
    if (mounted) _atualizar();
  }

  /// Ícone do menu; o menu que leva às mensagens (ele ou um filho) ganha o badge de não lidas.
  Widget _iconFor(Menu menu) {
    final icon = IconsMap.mdiIcons[menu.menuIcone];
    final widgetIcone = icon == null ? const Icon(Icons.error_outline) : Icon(icon);
    if (!DashboardUseCase.contemMensagens(menu)) return widgetIcone;
    return NaoLidasBadge(rotulo: widget.viewModel.rotuloBadge, child: widgetIcone);
  }

  /// Abre a escolha dos cards; salvo, a Dashboard muda na hora.
  Future<void> _personalizar() async {
    final vm = widget.viewModel.personalizar();
    final salvou = await DashboardPersonalizarForm.show(context, vm);
    if (salvou) widget.viewModel.usarCards(vm.cards);
    vm.dispose();
  }

  /// O card pelo código; nulo para um código que a tela não sabe mostrar.
  Widget? _card(String codigo) => switch (codigo) {
    DashboardCards.oracao => OracaoView(viewModel: widget.oracaoViewModel),
    DashboardCards.historicoLeitura => HistoricoResumoView(viewModel: widget.historicoViewModel),
    DashboardCards.versiculo => VersiculoView(viewModel: widget.versiculoViewModel),
    DashboardCards.musica => MusicaView(viewModel: widget.musicaViewModel),
    DashboardCards.anotacoes => AnotacoesResumoView(viewModel: widget.anotacoesViewModel),
    DashboardCards.marcacoes => MarcacoesResumoView(viewModel: widget.marcacoesViewModel),
    DashboardCards.eventos => switch (widget.eventosViewModel) {
      final vm? => ProximosEventosView(viewModel: vm),
      null => null,
    },
    _ => null,
  };

  /// Os cards visíveis, na ordem do usuário, separados por 16; sem nenhum, o aviso com o atalho para personalizar.
  List<Widget> _cards() {
    final cards = [for (final codigo in widget.viewModel.visiveis) ?_card(codigo)];
    if (cards.isEmpty) {
      final strings = AppLocalizations.of(context);
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Column(
            children: [
              Text(strings.translate('dashboardVazia'), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _personalizar,
                icon: const Icon(Icons.dashboard_customize_outlined),
                label: Text(strings.translate('dashboardPersonalizar')),
              ),
            ],
          ),
        ),
      ];
    }
    return [
      for (final (i, card) in cards.indexed) ...[if (i > 0) const SizedBox(height: 16), card],
    ];
  }

  Widget _buildMenu(MenuModel menuModel) {
    final menus = menuModel.menu;
    if (menus.isEmpty) {
      return Scaffold(body: Center(child: Text(AppLocalizations.of(context).translate('nenhumMenuDisponivel'))));
    }

    // A seleção fica sempre na dashboard; o título é o nome do app.
    final indiceDashboard = DashboardUseCase.indiceDashboard(menus);

    return Scaffold(
      appBar: AppBar(
        title: const Text(kNomeApp),
        actions: [
          IconButton(
            tooltip: AppLocalizations.of(context).translate('dashboardPersonalizar'),
            onPressed: _personalizar,
            icon: const Icon(Icons.dashboard_customize_outlined),
          ),
          const ThemeModeButton(),
          IconButton(
            tooltip: AppLocalizations.of(context).translate('sair'),
            onPressed: () => context.push(Routes.loggof),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: _cards(),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: indiceDashboard,
        onDestinationSelected: (index) => _selectMenu(menus[index], index, indiceDashboard),
        destinations: [
          for (final menu in menus)
            NavigationDestination(icon: _iconFor(menu), selectedIcon: _iconFor(menu), label: menu.menuNome),
        ],
      ),
    );
  }

  Widget _screen() {
    final menuCommand = widget.viewModel.menuCommand;
    final menuModel = widget.viewModel.menuModel;

    if (menuCommand.running && menuModel == null) {
      return const Loading();
    }

    if (menuModel != null) {
      return _buildMenu(menuModel);
    }

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(AppLocalizations.of(context).translate('falhaCarregarMenu')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: menuCommand.running ? null : menuCommand.execute,
              child: Text(AppLocalizations.of(context).translate('tentarNovamente')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: widget.viewModel, builder: (context, child) => _screen());
  }
}

class QuickCard extends StatelessWidget {
  final String title;
  final Widget icon;
  final VoidCallback onTap;

  const QuickCard({super.key, required this.title, required this.icon, required this.onTap});

  /// Largura do card.
  static const largura = 96.0;

  /// Altura do card e da faixa do submenu: cabe o ícone e o título em duas linhas.
  static const altura = 72.0;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largura,
      child: Card(
        // Um tom acima do fundo do bottom sheet (surfaceContainerLow).
        color: Theme.of(context).colorScheme.surfaceContainer,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            // Mais espaço em cima do que embaixo: o conteúdo fica alinhado no topo, mas mais ao centro do card.
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 2),
            child: Column(
              // Ícone no topo: alinhado entre os cards, com título de uma ou duas linhas.
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Mesma cor dos ícones do NavigationBar (padrão M3 para itens não selecionados).
                IconTheme.merge(
                  data: IconThemeData(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  child: icon,
                ),
                const SizedBox(height: 2),
                // O título ocupa o espaço abaixo do ícone e fica centralizado nele (uma ou duas linhas).
                Expanded(
                  child: Center(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      // Um ponto abaixo do bodySmall (12), para caber no card pequeno.
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, height: 1.2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
