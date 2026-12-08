import 'package:app/config/icons_map.dart';
import 'package:app/config/theme_mode_button.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

import '../../../../data/model/biblia/versiculo_texto_model.dart';
import '../../../../routing/routes.dart';
import 'busca_biblia_viewmodel.dart';

/// Tela "Buscar na Bíblia" (`Routes.buscaBiblia`, tela própria; item do menu Bíblia): versículos que contêm um texto
/// (`GET /v1/biblia/busca/:versaId`), sem diferenciar acentos e maiúsculas, na ordem da Bíblia.
///
/// - Topo: versão (a mesma da leitura; trocar aqui também troca lá), livro (opcional) e o campo de busca.
/// - Cada resultado mostra a referência e o texto, com o trecho buscado em destaque; tocar abre a leitura no
///   versículo (`Routes.bibliaLeitura` com `versNumero`), na versão da busca.
/// - "Carregar mais" traz a próxima página enquanto houver.
/// - Erros viram SnackBar; o do carregamento das versões fica na tela, com "Tentar novamente".
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeBusca], [iconeVersao], [iconeLivro], [iconeAbrir], [iconeAtualizar].
class BuscaBibliaView extends StatefulWidget {
  const BuscaBibliaView({super.key, required this.viewModel});

  final BuscaBibliaViewmodel viewModel;

  /// Ícone da tela (`menu_icone` de /busca-biblia), do campo e da lista vazia.
  static const iconeBusca = 'text-search';
  static const iconeVersao = 'book-multiple';
  static const iconeLivro = 'book-open-variant';
  static const iconeAbrir = 'chevron-right';
  static const iconeAtualizar = 'refresh';

  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      Icon(IconsMap.mdiIcons[chave] ?? fallback, color: color, size: size);

  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  State<BuscaBibliaView> createState() => _BuscaBibliaViewState();
}

class _BuscaBibliaViewState extends State<BuscaBibliaView> {
  BuscaBibliaViewmodel get _vm => widget.viewModel;
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _vm.buscarCommand.addListener(_onBuscar);
    _vm.maisCommand.addListener(_onMais);
  }

  @override
  void dispose() {
    _vm.buscarCommand.removeListener(_onBuscar);
    _vm.maisCommand.removeListener(_onMais);
    _controller.dispose();
    super.dispose();
  }

  void _onBuscar() => _mostrarErro(_vm.buscarCommand.result, _vm.buscarCommand.error, _vm.buscarCommand.clearResult);

  void _onMais() => _mostrarErro(_vm.maisCommand.result, _vm.maisCommand.error, _vm.maisCommand.clearResult);

  void _mostrarErro(Result? result, bool erro, VoidCallback limpar) {
    if (!mounted || !erro) return;
    final mensagem = BuscaBibliaView.mensagemErro(result);
    limpar();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  void _buscar() {
    FocusScope.of(context).unfocus();
    if (_vm.textoValido(_controller.text)) {
      _vm.buscarCommand.execute(_controller.text);
    } else {
      _mostrarErro(Result.error(HandledException(message: 'buscaTextoInvalido')), true, () {});
    }
  }

  void _abrirLeitura(VersiculoTextoModel versiculo) {
    final destino = _vm.destino(versiculo);
    if (destino == null) return;
    context.push(Uri(path: Routes.bibliaLeitura, queryParameters: destino.toQuery()).toString());
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: _vm, builder: (context, _) => _screen());

  Widget _screen() {
    final strings = AppLocalizations.of(context);
    final carregar = _vm.carregarCommand;

    final Widget body;
    if (_vm.versoes.isEmpty && (carregar.running || !carregar.error)) {
      body = const Loading();
    } else if (_vm.versoes.isEmpty) {
      body = _erroCarregamento(strings);
    } else {
      body = _conteudo(strings);
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.translate('buscaBiblia')), elevation: 0, actions: const [ThemeModeButton()]),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: body,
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
            Text(strings.translate(BuscaBibliaView.mensagemErro(command.result)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: command.running ? null : command.execute,
              icon: BuscaBibliaView.icone(BuscaBibliaView.iconeAtualizar, Icons.refresh),
              label: Text(strings.translate('tentarNovamente')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(AppLocalizations strings) {
    final resultados = _vm.resultados;
    final ocupado = _vm.buscarCommand.running || _vm.maisCommand.running;
    final itens = <Widget>[
      _filtros(strings),
      _campoBusca(strings),
      if (resultados == null)
        _vazio(strings.translate('buscaBibliaDica'))
      else if (resultados.isEmpty)
        _vazio(strings.translate('nenhumVersiculoEncontrado'))
      else ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            '${resultados.length}${_vm.temMais ? '+' : ''} ${strings.translate('versiculosEncontrados')}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        for (final versiculo in resultados) _resultado(versiculo, strings),
        if (_vm.temMais)
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton(
              onPressed: ocupado ? null : _vm.maisCommand.execute,
              child: Text(strings.translate('carregarMais')),
            ),
          ),
      ],
    ];

    return Column(
      children: [
        if (ocupado || _vm.carregarCommand.running) const LinearProgressIndicator(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: itens.length,
            itemBuilder: (context, index) => itens[index],
          ),
        ),
      ],
    );
  }

  Widget _filtros(AppLocalizations strings) {
    final ocupado = _vm.buscarCommand.running;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              key: ValueKey('versao-${_vm.versao?.versaId}'),
              initialValue: _vm.versao?.versaId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: strings.translate('versao'),
                prefixIcon: BuscaBibliaView.icone(BuscaBibliaView.iconeVersao, Icons.library_books_outlined),
              ),
              items: [
                for (final versao in _vm.versoes)
                  DropdownMenuItem(
                    value: versao.versaId,
                    child: Text(versao.versaCodigo, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: ocupado
                  ? null
                  : (versaId) {
                      final versao = _vm.versoes.where((v) => v.versaId == versaId).firstOrNull;
                      if (versao != null) _vm.selecionarVersao(versao);
                    },
            ),
          ),
          if (_vm.livros.isNotEmpty) ...[
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<int?>(
                key: ValueKey('livro-${_vm.livrId}'),
                initialValue: _vm.livrId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: strings.translate('livro'),
                  prefixIcon: BuscaBibliaView.icone(BuscaBibliaView.iconeLivro, Icons.menu_book_outlined),
                ),
                items: [
                  DropdownMenuItem<int?>(child: Text(strings.translate('todosLivros'))),
                  for (final livro in _vm.livros)
                    DropdownMenuItem<int?>(
                      value: livro.livrId,
                      child: Text(livro.livrNome, overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: ocupado ? null : _vm.selecionarLivro,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _campoBusca(AppLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        controller: _controller,
        maxLength: 100,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _buscar(),
        decoration: InputDecoration(
          hintText: strings.translate('buscaBibliaCampo'),
          counterText: '',
          prefixIcon: BuscaBibliaView.icone(BuscaBibliaView.iconeBusca, Icons.search),
          suffixIcon: IconButton(
            tooltip: strings.translate('buscar'),
            onPressed: _vm.buscarCommand.running ? null : _buscar,
            icon: const Icon(Icons.arrow_forward),
          ),
        ),
      ),
    );
  }

  Widget _vazio(String mensagem) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          BuscaBibliaView.icone(BuscaBibliaView.iconeBusca, Icons.search, size: 48, color: scheme.outline),
          const SizedBox(height: 12),
          Text(mensagem, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _resultado(VersiculoTextoModel versiculo, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirLeitura(versiculo),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      versiculo.referencia,
                      style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        style: textTheme.bodyMedium,
                        children: [
                          for (final trecho in _vm.trechos(versiculo))
                            TextSpan(
                              text: trecho.texto,
                              style: trecho.destaque
                                  ? TextStyle(
                                      fontWeight: FontWeight.bold,
                                      backgroundColor: scheme.secondaryContainer,
                                      color: scheme.onSecondaryContainer,
                                    )
                                  : null,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: strings.translate('abrirNaLeitura'),
                onPressed: () => _abrirLeitura(versiculo),
                icon: BuscaBibliaView.icone(BuscaBibliaView.iconeAbrir, Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
