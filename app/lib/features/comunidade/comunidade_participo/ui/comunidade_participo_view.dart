import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../moderacao/denuncia/ui/denuncia_viewmodel.dart';
import '../../comunidade/ui/comunidade_view.dart';
import '../../comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import '../../comunidade_lista/ui/widgets/comunidade_card.dart';
import '../../comunidade_lista/ui/widgets/comunidade_detalhe_dialog.dart';
import 'comunidade_participo_viewmodel.dart';

/// Tela "Comunidades que participo" (`Routes.comunidadeParticipo`, item de menu): comunidades em que o usuário tem
/// vínculo ativo (`/v1/comunidade/participo`).
///
/// - Cada comunidade mostra o mesmo card de "Encontrar comunidades" ([ComunidadeCard]); tocar abre o detalhe
///   ([ComunidadeDetalheDialog]): membros ativos, endereços, contatos, liderança e a participação.
/// - Primeiro carregamento: progresso; se falhar, mensagem com "Tentar novamente". Depois disso a lista é mantida, a
///   atualização (AppBar ou puxar para baixo) mostra uma barra de progresso e o erro vira SnackBar.
/// - Sem comunidades: `nenhumaComunidadeParticipo`.
///
/// Ícone (em `IconsMap.mdiIcons`): [icone], além de `ComunidadeView.iconeAtualizar`.
class ComunidadeParticipoView extends StatefulWidget {
  const ComunidadeParticipoView({super.key, required this.viewModel, this.denunciaViewModel, this.criarImagens});

  final ComunidadeParticipoViewmodel viewModel;

  /// Denúncia do nome da comunidade (no detalhe); nula esconde a ação.
  final DenunciaViewmodel? denunciaViewModel;

  /// Imagens da comunidade (no detalhe); nulo esconde a seção.
  final CriarComunidadeImagens? criarImagens;

  /// Ícone da tela (menu) e da mensagem sem comunidades.
  static const icone = 'home-heart';

  @override
  State<ComunidadeParticipoView> createState() => _ComunidadeParticipoViewState();
}

class _ComunidadeParticipoViewState extends State<ComunidadeParticipoView> {
  ComunidadeParticipoViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.carregarCommand.addListener(_onCarregar);
  }

  @override
  void didUpdateWidget(covariant ComunidadeParticipoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.viewModel.carregarCommand.removeListener(_onCarregar);
    _vm.carregarCommand.addListener(_onCarregar);
  }

  @override
  void dispose() {
    _vm.carregarCommand.removeListener(_onCarregar);
    super.dispose();
  }

  /// Erro de uma atualização com lista já mostrada vira SnackBar (a lista é mantida).
  void _onCarregar() {
    final command = _vm.carregarCommand;
    if (!mounted || !command.error || _vm.comunidades == null) return;
    final mensagem = ComunidadeView.mensagemErro(command.result);
    command.clearResult();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final carregar = _vm.carregarCommand;
        return Scaffold(
          appBar: AppBar(
            title: Text(strings.translate('comunidadesQueParticipo')),
            elevation: 0,
            actions: [
              IconButton(
                tooltip: strings.translate('atualizar'),
                onPressed: carregar.running ? null : carregar.execute,
                icon: ComunidadeView.icone(ComunidadeView.iconeAtualizar, Icons.refresh),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Column(
            children: [
              if (carregar.running && _vm.comunidades != null) const LinearProgressIndicator(),
              Expanded(child: _conteudo(context, strings)),
            ],
          ),
          // Pílula de ações flutuante, como nas outras telas de comunidade.
          extendBody: true,
          bottomNavigationBar: ViewBottomActions(
            backLabel: strings.translate('voltar'),
            hideActionsTooltip: strings.translate('ocultarAcoes'),
            showActionsTooltip: strings.translate('exibirAcoes'),
          ),
        );
      },
    );
  }

  Widget _conteudo(BuildContext context, AppLocalizations strings) {
    final command = _vm.carregarCommand;
    final comunidades = _vm.comunidades;

    if (comunidades == null && command.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.translate(ComunidadeView.mensagemErro(command.result)), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: command.running ? null : command.execute,
                icon: ComunidadeView.icone(ComunidadeView.iconeAtualizar, Icons.refresh),
                label: Text(strings.translate('tentarNovamente')),
              ),
            ],
          ),
        ),
      );
    }
    if (comunidades == null) return const Loading();

    return RefreshIndicator(
      onRefresh: command.execute,
      child: comunidades.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: SizedBox(height: constraints.maxHeight, child: _vazio(context, strings)),
              ),
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(top: 8, bottom: ViewBottomActions.margemInferior(context, 8)),
              itemCount: comunidades.length,
              itemBuilder: (context, index) {
                final comunidade = comunidades[index];
                return ComunidadeCard(
                  key: ValueKey('comunidadeParticipo${comunidade.comuId}'),
                  comunidade: comunidade,
                  onTap: () => ComunidadeDetalheDialog.show(
                    context,
                    viewModel: _vm.detalhe,
                    comunidade: comunidade,
                    denunciaViewModel: widget.denunciaViewModel,
                    criarImagens: widget.criarImagens,
                    onImagensAlteradas: _vm.carregarCommand.execute,
                  ),
                );
              },
            ),
    );
  }

  Widget _vazio(BuildContext context, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ComunidadeView.icone(ComunidadeParticipoView.icone, Icons.groups_outlined, size: 48, color: scheme.outline),
            const SizedBox(height: 12),
            Text(strings.translate('nenhumaComunidadeParticipo'), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
