import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../comunidade_lista_viewmodel.dart';

/// Pedido para entrar em uma comunidade ([show], no `DialogBottomSheet`): explica que o criador aprova, tem a
/// mensagem opcional (até `viewModel.mensagemMax`) e o botão "Enviar pedido".
///
/// "Enviar pedido" chama [enviar] com o sheet aberto (progresso e botões desabilitados). Se [enviar] devolver a chave
/// de um erro (ex.: `textoNaoPermitido` da moderação), ele aparece no campo e o sheet continua aberto para corrigir;
/// sem erro, fecha devolvendo `true`. Fechado sem enviar devolve nulo.
class SolicitarEntradaSheet extends StatefulWidget {
  const SolicitarEntradaSheet({super.key, required this.viewModel, required this.comuNome, required this.enviar});

  final ComunidadeListaViewmodel viewModel;
  final String comuNome;

  /// Envia o pedido com a mensagem; devolve a chave de tradução do erro, ou nula se deu certo.
  final Future<String?> Function(String mensagem) enviar;

  /// Abre o sheet; devolve `true` se o pedido foi enviado, ou nulo se fechou sem enviar.
  static Future<bool?> show(
    BuildContext context, {
    required ComunidadeListaViewmodel viewModel,
    required String comuNome,
    required Future<String?> Function(String mensagem) enviar,
  }) => DialogSheet.show<bool>(
    context,
    titulo: AppLocalizations.of(context).translate('pedirParaEntrar'),
    conteudo: SolicitarEntradaSheet(viewModel: viewModel, comuNome: comuNome, enviar: enviar),
  );

  @override
  State<SolicitarEntradaSheet> createState() => _SolicitarEntradaSheetState();
}

class _SolicitarEntradaSheetState extends State<SolicitarEntradaSheet> {
  final _mensagem = TextEditingController();
  String? _erro;
  bool _enviando = false;

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final erro = widget.viewModel.validarMensagem(_mensagem.text);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    final erroEnvio = await widget.enviar(_mensagem.text);
    if (!mounted) return;
    if (erroEnvio == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _enviando = false;
      _erro = erroEnvio;
    });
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
          enabled: !_enviando,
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
        if (_enviando) const LinearProgressIndicator(),
        DialogSheet.acoes([
          TextButton(
            onPressed: _enviando ? null : () => Navigator.of(context).pop(),
            child: Text(strings.translate('cancelar')),
          ),
          FilledButton(
            key: const ValueKey('enviarPedido'),
            onPressed: _enviando ? null : _enviar,
            child: Text(strings.translate('enviarPedido')),
          ),
        ]),
      ],
    );
  }
}
