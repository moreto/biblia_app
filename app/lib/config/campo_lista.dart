import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'dialog_sheet.dart';
import 'texto_busca.dart';

/// Uma opção de [CampoLista]/[ListaOpcoes]: o [valor] gravado, o [rotulo] já traduzido e um [icone] opcional.
class OpcaoLista<T> {
  const OpcaoLista(this.valor, this.rotulo, {this.icone});

  final T valor;
  final String rotulo;
  final Widget? icone;
}

/// Abre um [DialogSheet] com [titulo] e as [opcoes] em lista ([ListaOpcoes]), com [selecionado] marcada.
///
/// Completa com a opção tocada num record (`(valor: ...)`, para a opção `null` não se confundir com fechar), ou
/// `null` ao fechar pelo X/arrastar. O sheet fica na área segura e abaixo da AppBar
/// ([DialogSheet.show] com `abaixoDaAppBar`). Use para seleções fora de um campo (ex.: botão na AppBar); em formulário, use
/// [CampoLista].
Future<({T valor})?> escolherOpcao<T>(
  BuildContext context, {
  required String titulo,
  required List<OpcaoLista<T>> opcoes,
  required T selecionado,
}) {
  return DialogSheet.show<({T valor})>(
    context,
    titulo: titulo,
    abaixoDaAppBar: true,
    conteudo: Builder(
      builder: (sheet) => ListaOpcoes<T>(
        opcoes: opcoes,
        selecionado: selecionado,
        onEscolher: (v) => Navigator.of(sheet).pop((valor: v)),
      ),
    ),
  );
}

/// Campo de escolha para formulários em `DialogBottomSheet` (no lugar do `DropdownButtonFormField`): tem o visual
/// de um campo de texto com [rotulo] e, ao tocar, abre um [DialogSheet] com as [opcoes] em lista ([ListaOpcoes]).
///
/// - [valor] é a opção marcada; um valor fora de [opcoes] mostra o campo vazio.
/// - [onChanged] nulo desabilita o campo. Só é chamado quando a escolha muda.
/// - [decoration] acrescenta ícones e `isDense`; `labelText` vem de [rotulo] e o sufixo padrão é a seta.
class CampoLista<T> extends StatelessWidget {
  const CampoLista({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.opcoes,
    required this.onChanged,
    this.decoration = const InputDecoration(),
  });

  final String rotulo;
  final T valor;
  final List<OpcaoLista<T>> opcoes;
  final ValueChanged<T>? onChanged;
  final InputDecoration decoration;

  Future<void> _abrir(BuildContext context) async {
    final escolha = await escolherOpcao<T>(context, titulo: rotulo, opcoes: opcoes, selecionado: valor);
    if (escolha != null && escolha.valor != valor) onChanged?.call(escolha.valor);
  }

  @override
  Widget build(BuildContext context) {
    final habilitado = onChanged != null;
    final selecionada = opcoes.where((o) => o.valor == valor).firstOrNull;
    return Semantics(
      button: true,
      enabled: habilitado,
      child: InkWell(
        onTap: habilitado ? () => _abrir(context) : null,
        child: InputDecorator(
          isEmpty: selecionada == null,
          decoration: decoration.copyWith(
            labelText: rotulo,
            enabled: habilitado,
            suffixIcon: decoration.suffixIcon ?? const Icon(Icons.arrow_drop_down),
          ),
          child: Text(selecionada?.rotulo ?? '', maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}

/// Lista de [opcoes] com a [selecionado] marcada; tocar numa opção chama [onEscolher].
///
/// Com mais de [limiteBusca] opções ganha um campo de busca no topo (sem diferenciar acentos e maiúsculas).
/// Não rola sozinha: o `DialogBottomSheet` já rola o conteúdo.
class ListaOpcoes<T> extends StatefulWidget {
  const ListaOpcoes({super.key, required this.opcoes, required this.selecionado, required this.onEscolher});

  static const int limiteBusca = 10;

  final List<OpcaoLista<T>> opcoes;
  final T selecionado;
  final ValueChanged<T> onEscolher;

  @override
  State<ListaOpcoes<T>> createState() => _ListaOpcoesState<T>();
}

class _ListaOpcoesState<T> extends State<ListaOpcoes<T>> {
  String _filtro = '';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final busca = widget.opcoes.length > ListaOpcoes.limiteBusca;
    final filtro = semAcento(_filtro.trim());
    final visiveis = filtro.isEmpty
        ? widget.opcoes
        : widget.opcoes.where((o) => semAcento(o.rotulo).contains(filtro)).toList(growable: false);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (busca)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: strings.translate('buscar'),
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (texto) => setState(() => _filtro = texto),
            ),
          ),
        for (final opcao in visiveis)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            selected: opcao.valor == widget.selecionado,
            leading: opcao.icone,
            title: Text(opcao.rotulo),
            trailing: opcao.valor == widget.selecionado ? Icon(Icons.check, color: scheme.primary) : null,
            onTap: () => widget.onEscolher(opcao.valor),
          ),
      ],
    );
  }
}
