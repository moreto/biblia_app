import 'dart:async';

import 'package:app/config/command.dart';
import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../versiculo_indicacao/use_case/versiculo_indicacao_usecase.dart';
import '../biblia_leitura_view.dart';
import '../biblia_leitura_viewmodel.dart';

/// Indicações do versículo selecionado (`/v1/versiculo-indicacao`): total de indicações, a do usuário com o
/// comentário e as ações de indicar, atualizar o comentário e remover a indicação. Depois de indicar, a seção
/// "Indicar para" lista os usuários que recebem a indicação (`/v1/versiculo-indicacao-usuario`) e busca outros
/// (`/v1/usuario/busca`) para adicionar. Erros aparecem na própria folha. Aberta no `DialogBottomSheet` ([show]),
/// com a referência do versículo no topo.
class VersiculoIndicacaoSheet extends StatefulWidget {
  const VersiculoIndicacaoSheet({super.key, required this.viewModel});

  final BibliaLeituraViewmodel viewModel;

  /// Abre a folha com [titulo] (a referência do versículo) no topo.
  static Future<void> show(BuildContext context, {required BibliaLeituraViewmodel viewModel, required String titulo}) =>
      DialogSheet.show<void>(
        context,
        titulo: titulo,
        conteudo: VersiculoIndicacaoSheet(viewModel: viewModel),
      );

  /// Duração da animação que leva a busca de usuários para o topo da folha.
  static const duracaoRevelarBusca = Duration(milliseconds: 250);

  /// Espera depois da última tecla antes de buscar usuários.
  static const esperaBusca = Duration(milliseconds: 400);

  /// Ícones (em [IconsMap.mdiIcons]) da seção "Indicar para".
  static const iconeBuscarUsuario = 'account-search-outline';
  static const iconeAdicionarUsuario = 'account-plus-outline';

  @override
  State<VersiculoIndicacaoSheet> createState() => _VersiculoIndicacaoSheetState();
}

class _VersiculoIndicacaoSheetState extends State<VersiculoIndicacaoSheet> {
  final _comentario = TextEditingController();
  final _busca = TextEditingController();
  final _buscaFocus = FocusNode();
  final _buscaKey = GlobalKey();
  Timer? _esperaBusca;

  /// Último resultado de busca já revelado; muda quando chega outro resultado.
  Object? _encontradosRevelados;

  /// `vindId` cujo comentário já foi copiado para o campo; evita sobrescrever o que o usuário digita.
  int? _comentarioDe;

  BibliaLeituraViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _buscaFocus.addListener(_onBuscaFoco);
    _vm.addListener(_onViewModelAlterado);
    // O aviso de notificado é da inclusão feita nesta folha, não de uma anterior.
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.adicionarIndicadoCommand.clearResult());
  }

  @override
  void dispose() {
    _vm.removeListener(_onViewModelAlterado);
    _esperaBusca?.cancel();
    _buscaFocus.dispose();
    _busca.dispose();
    _comentario.dispose();
    super.dispose();
  }

  void _sincronizarComentario() {
    final minha = _vm.indicacoes?.minha;
    if (minha?.vindId != _comentarioDe) {
      _comentarioDe = minha?.vindId;
      _comentario.text = minha?.vindComentario ?? '';
    }
  }

  String? _erro() {
    for (final Command command in [
      _vm.indicacoesCommand,
      _vm.indicarCommand,
      _vm.removerIndicacaoCommand,
      _vm.adicionarIndicadoCommand,
      _vm.removerIndicadoCommand,
    ]) {
      if (command.error) return BibliaLeituraView.mensagemErro(command.result);
    }
    return _vm.erroBuscaUsuarios;
  }

  void _onBuscaFoco() {
    if (_buscaFocus.hasFocus) _revelarBusca();
  }

  /// Chegou outro resultado de busca: rola de novo, pois a lista cresceu abaixo do campo.
  void _onViewModelAlterado() {
    final encontrados = _vm.usuariosEncontrados;
    if (identical(encontrados, _encontradosRevelados)) return;
    _encontradosRevelados = encontrados;
    if (_buscaFocus.hasFocus) _revelarBusca();
  }

  /// Rola a folha até o campo de busca, deixando o resultado (que fica abaixo dele) visível acima do teclado.
  void _revelarBusca() {
    const duracao = VersiculoIndicacaoSheet.duracaoRevelarBusca;
    // Depois do frame: o resultado novo já entrou no layout e a rolagem alcança o fim da lista.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final contexto = _buscaKey.currentContext;
      if (contexto == null || !contexto.mounted) return;
      Scrollable.ensureVisible(contexto, duration: duracao, curve: Curves.easeOut);
    });
  }

  /// Busca usuários depois de uma pausa na digitação; texto curto só limpa o resultado.
  void _onBuscaAlterada(String texto) {
    _esperaBusca?.cancel();
    if (_vm.adicionarIndicadoCommand.completed) _vm.adicionarIndicadoCommand.clearResult();
    if (texto.trim().length < _vm.buscaUsuarioMinimo) {
      _vm.limparBuscaUsuarios();
      return;
    }
    _esperaBusca = Timer(VersiculoIndicacaoSheet.esperaBusca, () => _vm.buscarUsuarios(texto));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: Listenable.merge([
        _vm,
        _vm.indicarCommand,
        _vm.removerIndicacaoCommand,
        _vm.indicacoesCommand,
        _vm.adicionarIndicadoCommand,
        _vm.removerIndicadoCommand,
      ]),
      builder: (context, _) {
        final versiculo = _vm.versiculoSelecionado;
        if (versiculo == null) return const SizedBox.shrink();

        _sincronizarComentario();
        final indicacoes = _vm.indicacoes;
        final minha = indicacoes?.minha;
        final gravando = _vm.indicarCommand.running || _vm.removerIndicacaoCommand.running;
        final erro = _erro();

        // O DialogBottomSheet já rola o conteúdo e sobe com o teclado; a referência do versículo é o título.
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(versiculo.versTexto, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
            const SizedBox(height: 16),
            if (indicacoes == null && _vm.indicacoesCommand.running)
              const Center(child: CircularProgressIndicator())
            else if (indicacoes != null) ...[
              _total(indicacoes, strings),
              const SizedBox(height: 12),
              TextField(
                controller: _comentario,
                enabled: !gravando,
                maxLength: VersiculoIndicacaoUseCase.comentarioMaximo,
                minLines: 4,
                maxLines: 10,
                keyboardType: TextInputType.multiline,
                decoration: InputDecoration(
                  labelText: strings.translate('comentarioOpcional'),
                  alignLabelWithHint: true,
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              // OverflowBar empilha os botões quando não cabem lado a lado.
              OverflowBar(
                alignment: MainAxisAlignment.spaceBetween,
                overflowAlignment: OverflowBarAlignment.end,
                overflowSpacing: 8,
                children: [
                  if (minha != null)
                    TextButton.icon(
                      onPressed: gravando ? null : _vm.removerIndicacaoCommand.execute,
                      icon: BibliaLeituraView.icone(BibliaLeituraView.iconeRemover, Icons.delete_outline),
                      label: Text(strings.translate('removerIndicacao')),
                    )
                  else
                    const SizedBox.shrink(),
                  FilledButton.icon(
                    onPressed: gravando ? null : () => _vm.indicarCommand.execute(_comentario.text),
                    icon: BibliaLeituraView.icone(BibliaLeituraView.iconeIndicar, Icons.thumb_up_outlined),
                    label: Text(strings.translate(minha == null ? 'indicarVersiculo' : 'atualizarIndicacao')),
                  ),
                ],
              ),
              // O erro fica logo abaixo dos botões, onde o usuário está olhando (a seção "Indicar para" pode
              // empurrá-lo para fora da tela).
              if (erro != null) _mensagemErro(erro, strings),
              const Divider(height: 32),
              ..._indicarPara(minha != null, gravando, strings),
            ] else if (erro != null)
              _mensagemErro(erro, strings),
          ],
        );
      },
    );
  }

  Widget _mensagemErro(String erro, AppLocalizations strings) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      key: const Key('indicacaoErro'),
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: cores.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(strings.translate(erro), style: TextStyle(color: cores.error)),
          ),
        ],
      ),
    );
  }

  /// Seção "Indicar para": destinatários da indicação (removíveis) e busca de usuários para adicionar. Antes de
  /// indicar o versículo, só mostra a orientação.
  List<Widget> _indicarPara(bool indicado, bool gravando, AppLocalizations strings) {
    final textTheme = Theme.of(context).textTheme;
    final titulo = Text(strings.translate('indicarPara'), style: textTheme.titleMedium);
    if (!indicado) {
      return [
        titulo,
        const SizedBox(height: 4),
        Text(strings.translate('indiqueParaAdicionarUsuarios'), style: textTheme.bodySmall),
      ];
    }

    final ocupado = gravando || _vm.adicionarIndicadoCommand.running || _vm.removerIndicadoCommand.running;
    final encontrados = _vm.usuariosEncontrados;
    final buscou = _busca.text.trim().length >= _vm.buscaUsuarioMinimo;

    return [
      titulo,
      const SizedBox(height: 8),
      if (_vm.indicados.isEmpty)
        Text(strings.translate('nenhumUsuarioIndicado'), style: textTheme.bodySmall)
      else
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final indicado in _vm.indicados)
              InputChip(
                label: Text(
                  _vm.nomeUsuario(udetNome: indicado.udetNome, udetUsuario: indicado.udetUsuario) ??
                      '#${indicado.usuaId}',
                ),
                tooltip: indicado.udetUsuario == null ? null : '@${indicado.udetUsuario}',
                deleteButtonTooltipMessage: strings.translate('removerUsuarioIndicado'),
                onDeleted: ocupado
                    ? null
                    : () {
                        _vm.adicionarIndicadoCommand.clearResult();
                        _vm.removerIndicadoCommand.execute(indicado);
                      },
              ),
          ],
        ),
      // A API avisa o usuário incluído (e-mail) assim que ele é adicionado.
      if (_vm.adicionarIndicadoCommand.completed)
        Padding(
          key: const Key('usuarioIndicadoNotificado'),
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Icon(Icons.mark_email_read_outlined, size: 18, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.translate('usuarioIndicadoNotificado'),
                  style: textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            ],
          ),
        ),
      const SizedBox(height: 12),
      TextField(
        key: _buscaKey,
        controller: _busca,
        focusNode: _buscaFocus,
        // Sobra abaixo do campo ao rolar até ele, para o resultado não ficar atrás do teclado.
        scrollPadding: const EdgeInsets.only(top: 20, bottom: 240),
        enabled: !ocupado,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        onChanged: _onBuscaAlterada,
        decoration: InputDecoration(
          labelText: strings.translate('buscarUsuario'),
          hintText: strings.translate('buscarUsuarioDica'),
          prefixIcon: BibliaLeituraView.icone(VersiculoIndicacaoSheet.iconeBuscarUsuario, Icons.person_search_outlined),
          border: const OutlineInputBorder(),
        ),
      ),
      if (_vm.buscandoUsuarios) const LinearProgressIndicator(),
      if (buscou && !_vm.buscandoUsuarios && encontrados.isEmpty && _vm.erroBuscaUsuarios == null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(strings.translate('nenhumUsuarioEncontrado'), style: textTheme.bodySmall),
        ),
      for (final usuario in encontrados)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(_vm.nomeUsuario(udetNome: usuario.udetNome, udetUsuario: usuario.udetUsuario) ?? ''),
          subtitle: usuario.udetUsuario == null ? null : Text('@${usuario.udetUsuario}'),
          trailing: IconButton(
            tooltip: strings.translate('adicionarUsuarioIndicado'),
            onPressed: ocupado ? null : () => _vm.adicionarIndicadoCommand.execute(usuario),
            icon: BibliaLeituraView.icone(VersiculoIndicacaoSheet.iconeAdicionarUsuario, Icons.person_add_alt_outlined),
          ),
        ),
    ];
  }

  Widget _total(IndicacoesVersiculo indicacoes, AppLocalizations strings) {
    final minha = indicacoes.minha != null;
    return Row(
      children: [
        BibliaLeituraView.icone(
          minha ? BibliaLeituraView.iconeIndicado : BibliaLeituraView.iconeIndicar,
          minha ? Icons.thumb_up : Icons.thumb_up_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${indicacoes.total} ${strings.translate('indicacoes')}'
            '${minha ? ' · ${strings.translate('voceIndicou')}' : ''}',
          ),
        ),
      ],
    );
  }
}
