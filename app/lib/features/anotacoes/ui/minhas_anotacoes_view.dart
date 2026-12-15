import 'package:app/config/icons_map.dart';
import 'package:app/config/theme_mode_button.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

import '../../../config/anotacao_leitura.dart';
import '../../../routing/routes.dart';
import '../use_case/minhas_anotacoes_usecase.dart';
import 'minhas_anotacoes_viewmodel.dart';

/// Tela "Minhas anotações" (`Routes.minhasAnotacoes`, tela própria; item do menu Bíblia): todas as anotações feitas
/// na leitura, de todas as versões, da mais recente para a mais antiga.
///
/// - Topo: busca (texto da anotação, livro e tags) e filtro por tag, com a quantidade de cada uma.
/// - Cada anotação mostra o livro, o capítulo e a versão, a data, o texto e as tags. Tocar abre o capítulo em
///   `Routes.bibliaLeitura`, na versão da anotação; ao voltar, a lista é recarregada. O ícone de excluir pede
///   confirmação.
/// - Primeiro carregamento: progresso; se falhar, mensagem com "Tentar novamente". Depois disso, erros viram SnackBar.
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeAnotacoes], [iconeBusca], [iconeTag], [iconeExcluir], [iconeAtualizar].
class MinhasAnotacoesView extends StatefulWidget {
  const MinhasAnotacoesView({super.key, required this.viewModel});

  final MinhasAnotacoesViewmodel viewModel;

  /// Ícone da tela (`menu_icone` de /minhas-anotacoes) e da lista vazia.
  static const iconeAnotacoes = 'note-text-outline';
  static const iconeBusca = 'magnify';
  static const iconeTag = 'tag-outline';
  static const iconeExcluir = 'delete-outline';
  static const iconeAtualizar = 'refresh';

  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      Icon(IconsMap.mdiIcons[chave] ?? fallback, color: color, size: size);

  /// Mensagem (chave de tradução) do erro do comando.
  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  State<MinhasAnotacoesView> createState() => _MinhasAnotacoesViewState();
}

class _MinhasAnotacoesViewState extends State<MinhasAnotacoesView> {
  MinhasAnotacoesViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.carregarCommand.addListener(_onCarregar);
    _vm.excluirCommand.addListener(_onExcluir);
  }

  @override
  void dispose() {
    _vm.carregarCommand.removeListener(_onCarregar);
    _vm.excluirCommand.removeListener(_onExcluir);
    super.dispose();
  }

  void _onCarregar() {
    if (_vm.itens == null) return;
    _mostrarErro(_vm.carregarCommand.result, _vm.carregarCommand.error, _vm.carregarCommand.clearResult);
  }

  void _onExcluir() =>
      _mostrarErro(_vm.excluirCommand.result, _vm.excluirCommand.error, _vm.excluirCommand.clearResult);

  void _mostrarErro(Result? result, bool erro, VoidCallback limpar) {
    if (!mounted || !erro) return;
    final mensagem = MinhasAnotacoesView.mensagemErro(result);
    limpar();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  Future<void> _abrirLeitura(AnotacaoItem item) async {
    await context.push(Uri(path: Routes.bibliaLeitura, queryParameters: _vm.destino(item).toQuery()).toString());
    if (mounted && !_vm.carregarCommand.running) _vm.carregarCommand.execute();
  }

  void _confirmarExclusao(AnotacaoItem item) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('excluirAnotacao'),
        description: item.anotacao.texto,
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _vm.excluirCommand.execute(item);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _vm, builder: (context, _) => _screen());

  Widget _screen() {
    final strings = AppLocalizations.of(context);
    final command = _vm.carregarCommand;
    final itens = _vm.itens;

    final Widget body;
    if (itens == null && !command.error) {
      body = const Loading();
    } else if (itens == null) {
      body = _erroCarregamento(strings);
    } else {
      body = _conteudo(itens, strings);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.translate('minhasAnotacoes')),
        elevation: 0,
        actions: [
          const ThemeModeButton(),
          IconButton(
            tooltip: strings.translate('atualizar'),
            onPressed: command.running ? null : command.execute,
            icon: MinhasAnotacoesView.icone(MinhasAnotacoesView.iconeAtualizar, Icons.refresh),
          ),
        ],
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: body,
      // Pílula de ações flutuante, como na leitura: o conteúdo passa por trás, sem faixa de fundo no rodapé.
      extendBody: true,
      bottomNavigationBar: ViewBottomActions(
        backLabel: strings.translate('voltar'),
        hideActionsTooltip: strings.translate('ocultarAcoes'),
        showActionsTooltip: strings.translate('exibirAcoes'),
      ),
    );
  }

  Widget _erroCarregamento(AppLocalizations strings) {
    final command = _vm.carregarCommand;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.translate(MinhasAnotacoesView.mensagemErro(command.result)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: command.running ? null : command.execute,
              icon: MinhasAnotacoesView.icone(MinhasAnotacoesView.iconeAtualizar, Icons.refresh),
              label: Text(strings.translate('tentarNovamente')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(List<AnotacaoItem> itens, AppLocalizations strings) {
    final filtradas = _vm.filtradas;
    final lista = <Widget>[
      if (itens.isEmpty)
        _vazio(strings.translate('nenhumaAnotacao'))
      else ...[
        _busca(strings),
        if (_vm.tags.isNotEmpty) _filtros(itens, strings),
        if (filtradas.isEmpty) _vazio(strings.translate('nenhumaAnotacaoNoFiltro')),
        for (final item in filtradas) _anotacao(item, strings),
      ],
    ];

    return Column(
      children: [
        if (_vm.carregarCommand.running || _vm.excluirCommand.running) const LinearProgressIndicator(),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _vm.carregarCommand.execute,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: ViewBottomActions.margemInferior(context, 16)),
              itemCount: lista.length,
              itemBuilder: (context, index) => lista[index],
            ),
          ),
        ),
      ],
    );
  }

  Widget _busca(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: TextFormField(
        initialValue: _vm.texto,
        onChanged: _vm.buscar,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: strings.translate('buscarAnotacoes'),
          prefixIcon: MinhasAnotacoesView.icone(MinhasAnotacoesView.iconeBusca, Icons.search),
        ),
      ),
    );
  }

  Widget _filtros(List<AnotacaoItem> itens, AppLocalizations strings) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${strings.translate('todos')} (${itens.length})'),
              selected: _vm.tagId == null,
              showCheckmark: false,
              onSelected: (_) => _vm.selecionarTag(null),
            ),
          ),
          for (final tag in _vm.tags)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                avatar: CircleAvatar(backgroundColor: tag.cor.cor, radius: 6),
                label: Text('${tag.nome} (${_vm.quantidade(tag.id)})'),
                selected: _vm.tagId == tag.id,
                showCheckmark: false,
                onSelected: (_) => _vm.selecionarTag(tag.id),
              ),
            ),
        ],
      ),
    );
  }

  Widget _vazio(String mensagem) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          MinhasAnotacoesView.icone(
            MinhasAnotacoesView.iconeAnotacoes,
            Icons.sticky_note_2_outlined,
            size: 48,
            color: scheme.outline,
          ),
          const SizedBox(height: 12),
          Text(mensagem, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _anotacao(AnotacaoItem item, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final c = item.capitulo;
    final versao = item.versao.isEmpty ? '' : ' · ${item.versao}';
    final data = MaterialLocalizations.of(context).formatMediumDate(item.anotacao.atualizadaEm.toLocal());
    final tags = _vm.tagsDe(item);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirLeitura(item),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 4, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.livro} ${c.capiNumero}$versao',
                      style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(data, style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
                  IconButton(
                    tooltip: strings.translate('excluir'),
                    onPressed: _vm.excluirCommand.running ? null : () => _confirmarExclusao(item),
                    icon: MinhasAnotacoesView.icone(MinhasAnotacoesView.iconeExcluir, Icons.delete_outline),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Text(item.anotacao.texto, maxLines: 6, overflow: TextOverflow.ellipsis),
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 4, children: [for (final tag in tags) _tag(tag)]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(TagLeitura tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: tag.cor.cor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(backgroundColor: tag.cor.cor, radius: 4),
          const SizedBox(width: 4),
          Text(tag.nome, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
