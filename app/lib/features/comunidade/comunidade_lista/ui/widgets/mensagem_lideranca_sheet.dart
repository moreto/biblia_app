import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../comunidade_lista_viewmodel.dart';

/// Mensagem a uma pessoa da liderança da comunidade ([show], no `DialogBottomSheet`): mostra para quem (nome, cargo e
/// comunidade), explica que ela recebe por e-mail e nas mensagens do app, e tem o texto obrigatório (até
/// `viewModel.mensagemLiderancaMax`) e o botão "Enviar mensagem". Fecha devolvendo o texto; quem envia de fato é o
/// detalhe, pelo `mensagemLiderancaCommand`.
class MensagemLiderancaSheet extends StatefulWidget {
  const MensagemLiderancaSheet({super.key, required this.viewModel, required this.pessoa, required this.comuNome});

  final ComunidadeListaViewmodel viewModel;
  final ComunidadeHumanogramaModel pessoa;
  final String comuNome;

  /// Ícone do botão e do título (em `IconsMap.mdiIcons`).
  static const icone = 'message-text-outline';

  /// Abre o sheet; devolve o texto digitado, ou nulo se fechou sem enviar.
  static Future<String?> show(
    BuildContext context, {
    required ComunidadeListaViewmodel viewModel,
    required ComunidadeHumanogramaModel pessoa,
    required String comuNome,
  }) => DialogSheet.show<String>(
    context,
    titulo: AppLocalizations.of(context).translate('enviarMensagem'),
    conteudo: MensagemLiderancaSheet(viewModel: viewModel, pessoa: pessoa, comuNome: comuNome),
  );

  @override
  State<MensagemLiderancaSheet> createState() => _MensagemLiderancaSheetState();
}

class _MensagemLiderancaSheetState extends State<MensagemLiderancaSheet> {
  final _mensagem = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  void _enviar() {
    final erro = widget.viewModel.validarMensagemLideranca(_mensagem.text);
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
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final cargo = widget.pessoa.chcaCargo?.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.pessoa.nome, style: textTheme.titleMedium),
        Text(
          [if (cargo != null && cargo.isNotEmpty) cargo, widget.comuNome].join(' · '),
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        Text(
          strings.translate('mensagemLiderancaExplicacao'),
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('mensagemLideranca'),
          controller: _mensagem,
          autofocus: true,
          minLines: 3,
          maxLines: 6,
          maxLength: widget.viewModel.mensagemLiderancaMax,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_erro != null) setState(() => _erro = null);
          },
          decoration: InputDecoration(
            labelText: strings.translate('mensagem'),
            hintText: strings.translate('mensagemLiderancaDica'),
            errorText: _erro == null ? null : strings.translate(_erro!),
            border: const OutlineInputBorder(),
          ),
        ),
        DialogSheet.acoes([
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('cancelar'))),
          FilledButton(
            key: const ValueKey('enviarMensagemLideranca'),
            onPressed: _enviar,
            child: Text(strings.translate('enviarMensagem')),
          ),
        ]),
      ],
    );
  }
}
