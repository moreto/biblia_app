import 'package:app/config/icons_map.dart';
import 'package:app/config/theme_mode_button.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import 'moderacao_fila_viewmodel.dart';
import 'widgets/moderacao_detalhe_dialog.dart';

/// Tela "Moderação" (`Routes.moderacao`, tela própria, não é aba): fila de conteúdos denunciados pelos usuários ou
/// apontados pelo filtro de termos da API (`/v1/moderacao`). Só o perfil Administrador usa a fila: para os demais a
/// API responde 403 `acessoNegado`, mostrado no lugar da lista; o item de menu também é só desse perfil.
///
/// - Topo: situação ("Pendentes", "Mantidos", "Ocultos").
/// - Cada item mostra o tipo do conteúdo, o autor, a data, o começo do texto, a quantidade de denúncias com os
///   motivos e, se veio do filtro, os termos encontrados. Tocar abre o [ModeracaoDetalheDialog] (manter ou ocultar).
/// - Primeiro carregamento: progresso; se falhar, mensagem e "Tentar novamente". Depois disso a lista é mantida; erro
///   de atualização vira SnackBar. Vazio: `nenhumItemModeracao`.
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeTela], [iconeDenuncias], [iconeFiltro], [iconeAutor] e [iconeAtualizar].
class ModeracaoFilaView extends StatefulWidget {
  const ModeracaoFilaView({super.key, required this.viewModel});

  final ModeracaoFilaViewmodel viewModel;

  /// Tela (vazio e erro); também o ícone do menu de /moderacao.
  static const iconeTela = 'shield-check-outline';
  static const iconeDenuncias = 'flag-outline';
  static const iconeFiltro = 'filter-outline';
  static const iconeAutor = 'account-outline';
  static const iconeAtualizar = 'refresh';

  /// Ícone de [IconsMap.mdiIcons] pela chave; usa [fallback] se a chave não estiver mapeada.
  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      Icon(IconsMap.mdiIcons[chave] ?? fallback, color: color, size: size);

  /// Mensagem (chave de tradução) do erro do comando.
  static String mensagemErro(ModeracaoFilaViewmodel vm, Result? result) => switch (result) {
    Error(error: final error) => vm.mensagemErro(error),
    _ => kDefaultAppError,
  };

  @override
  State<ModeracaoFilaView> createState() => _ModeracaoFilaViewState();
}

class _ModeracaoFilaViewState extends State<ModeracaoFilaView> {
  ModeracaoFilaViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.carregarCommand.addListener(_onCarregar);
  }

  @override
  void didUpdateWidget(covariant ModeracaoFilaView oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.viewModel.carregarCommand.removeListener(_onCarregar);
    _vm.carregarCommand.addListener(_onCarregar);
  }

  @override
  void dispose() {
    _vm.carregarCommand.removeListener(_onCarregar);
    super.dispose();
  }

  /// Erro de atualização (com fila já carregada) vira SnackBar.
  void _onCarregar() {
    final command = _vm.carregarCommand;
    if (!mounted || !command.error || _vm.fila == null) return;
    final mensagem = ModeracaoFilaView.mensagemErro(_vm, command.result);
    command.clearResult();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem)), behavior: SnackBarBehavior.floating),
      );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _vm, builder: (context, _) => _screen());

  Widget _screen() {
    final strings = AppLocalizations.of(context);
    final command = _vm.carregarCommand;
    final fila = _vm.fila;

    final Widget conteudo;
    if (fila == null && !command.error) {
      conteudo = const Loading();
    } else if (fila == null) {
      conteudo = _erroCarregamento(strings);
    } else {
      conteudo = RefreshIndicator(
        onRefresh: command.execute,
        child: fila.isEmpty
            ? LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(height: constraints.maxHeight, child: _vazio(strings)),
                ),
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(top: 8, bottom: ViewBottomActions.margemInferior(context, 8)),
                itemCount: fila.length,
                itemBuilder: (context, index) => _item(fila[index], strings),
              ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.translate('moderacao')),
        elevation: 0,
        actions: [
          const ThemeModeButton(),
          IconButton(
            tooltip: strings.translate('atualizar'),
            onPressed: command.running ? null : command.execute,
            icon: ModeracaoFilaView.icone(ModeracaoFilaView.iconeAtualizar, Icons.refresh),
          ),
        ],
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          if (command.running && fila != null) const LinearProgressIndicator() else const SizedBox(height: 4),
          _situacoes(strings),
          Expanded(child: conteudo),
        ],
      ),
      // Pílula de ações flutuante, como na leitura: o conteúdo passa por trás, sem faixa de fundo no rodapé.
      extendBody: true,
      bottomNavigationBar: ViewBottomActions(
        backLabel: strings.translate('voltar'),
        hideActionsTooltip: strings.translate('ocultarAcoes'),
        showActionsTooltip: strings.translate('exibirAcoes'),
      ),
    );
  }

  Widget _situacoes(AppLocalizations strings) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final situacao in ModeracaoStatus.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                key: Key('situacao_${situacao.valor}'),
                selected: _vm.situacao == situacao,
                onSelected: (_) => _vm.selecionarSituacao(situacao),
                label: Text(strings.translate(situacao.chave)),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _item(ModeracaoItemModel item, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final secundario = textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final autor = _vm.autor(item);
    final data = _vm.data(item.createdAt);

    return Card(
      key: Key('moderacao_${item.modeId}'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ModeracaoDetalheDialog.show(context, viewModel: _vm, item: item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      strings.translate(item.modeTipo?.chave ?? 'moderacaoTipoDesconhecido'),
                      style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (data != null) Text(data, style: secundario),
                ],
              ),
              if (autor != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Row(
                    children: [
                      ModeracaoFilaView.icone(
                        ModeracaoFilaView.iconeAutor,
                        Icons.person_outline,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(autor, style: secundario, overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Text(item.modeTexto, maxLines: 4, overflow: TextOverflow.ellipsis, style: textTheme.bodyMedium),
              const SizedBox(height: 8),
              ModeracaoDetalheDialog.sinais(context, item),
            ],
          ),
        ),
      ),
    );
  }

  Widget _erroCarregamento(AppLocalizations strings) {
    final command = _vm.carregarCommand;
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ModeracaoFilaView.icone(
              ModeracaoFilaView.iconeTela,
              Icons.shield_outlined,
              size: 48,
              color: scheme.outline,
            ),
            const SizedBox(height: 12),
            Text(strings.translate(ModeracaoFilaView.mensagemErro(_vm, command.result)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: command.running ? null : command.execute,
              icon: ModeracaoFilaView.icone(ModeracaoFilaView.iconeAtualizar, Icons.refresh),
              label: Text(strings.translate('tentarNovamente')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vazio(AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ModeracaoFilaView.icone(
              ModeracaoFilaView.iconeTela,
              Icons.shield_outlined,
              size: 48,
              color: scheme.outline,
            ),
            const SizedBox(height: 12),
            Text(strings.translate('nenhumItemModeracao'), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
