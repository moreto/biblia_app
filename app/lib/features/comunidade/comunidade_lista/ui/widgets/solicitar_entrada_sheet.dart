import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../comunidade_lista_viewmodel.dart';

/// Pedido para entrar em uma comunidade ([show], no `DialogBottomSheet`): explica que o criador aprova, tem a
/// mensagem opcional (até `viewModel.mensagemMax`) e o botão "Enviar pedido". Fecha devolvendo a mensagem (vazia
/// se não houver); quem envia de fato é o detalhe, pelo `solicitarCommand`.
class SolicitarEntradaSheet extends StatefulWidget {
  const SolicitarEntradaSheet({super.key, required this.viewModel, required this.comuNome});

  final ComunidadeListaViewmodel viewModel;
  final String comuNome;

  /// Abre o sheet; devolve a mensagem digitada, ou nulo se fechou sem enviar.
  static Future<String?> show(
    BuildContext context, {
    required ComunidadeListaViewmodel viewModel,
    required String comuNome,
  }) => DialogSheet.show<String>(
    context,
    titulo: AppLocalizations.of(context).translate('pedirParaEntrar'),
    conteudo: SolicitarEntradaSheet(viewModel: viewModel, comuNome: comuNome),
  );

  @override
  State<SolicitarEntradaSheet> createState() => _SolicitarEntradaSheetState();
}

class _SolicitarEntradaSheetState extends State<SolicitarEntradaSheet> {
  final _mensagem = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  void _enviar() {
    final erro = widget.viewModel.validarMensagem(_mensagem.text);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).pop(_mensagem.text);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.comuNome, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          strings.translate('pedidoEntradaExplicacao'),
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('mensagemPedido'),
          controller: _mensagem,
          minLines: 2,
          maxLines: 4,
          maxLength: widget.viewModel.mensagemMax,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: strings.translate('mensagemOpcional'),
            hintText: strings.translate('mensagemPedidoDica'),
            errorText: _erro == null ? null : strings.translate(_erro!),
            border: const OutlineInputBorder(),
          ),
        ),
        DialogSheet.acoes([
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('cancelar'))),
          FilledButton(
            key: const ValueKey('enviarPedido'),
            onPressed: _enviar,
            child: Text(strings.translate('enviarPedido')),
          ),
        ]),
      ],
    );
  }
}
