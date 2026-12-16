import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../comunidade_lista_viewmodel.dart';

/// Mensagem a uma pessoa da liderança da comunidade ([show], no `DialogBottomSheet`): mostra para quem (nome, cargo e
/// comunidade), explica que ela recebe por e-mail e nas mensagens do app, e tem o texto obrigatório (até
/// `viewModel.mensagemLiderancaMax`) e o botão "Enviar mensagem".
///
/// "Enviar mensagem" chama [enviar] com o sheet aberto (progresso e botões desabilitados). Se [enviar] devolver a
/// chave de um erro (ex.: `textoNaoPermitido` da moderação), ele aparece no campo e o sheet continua aberto para
/// corrigir; sem erro, o sheet mostra a confirmação (`mensagemLiderancaEnviada`) com "Fechar", que devolve `true`
/// (um SnackBar ficaria escondido atrás do detalhe da comunidade). Fechado sem enviar devolve nulo.
class MensagemLiderancaSheet extends StatefulWidget {
  const MensagemLiderancaSheet({
    super.key,
    required this.viewModel,
    required this.pessoa,
    required this.comuNome,
    required this.enviar,
  });

  final ComunidadeListaViewmodel viewModel;
  final ComunidadeHumanogramaModel pessoa;
  final String comuNome;

  /// Envia o texto; devolve a chave de tradução do erro, ou nula se deu certo.
  final Future<String?> Function(String texto) enviar;

  /// Ícone do botão e do título (em `IconsMap.mdiIcons`).
  static const icone = 'message-text-outline';

  /// Abre o sheet; devolve `true` se a mensagem foi enviada, ou nulo se fechou sem enviar.
  static Future<bool?> show(
    BuildContext context, {
    required ComunidadeListaViewmodel viewModel,
    required ComunidadeHumanogramaModel pessoa,
    required String comuNome,
    required Future<String?> Function(String texto) enviar,
  }) => DialogSheet.show<bool>(
    context,
    titulo: AppLocalizations.of(context).translate('enviarMensagem'),
    conteudo: MensagemLiderancaSheet(viewModel: viewModel, pessoa: pessoa, comuNome: comuNome, enviar: enviar),
  );

  @override
  State<MensagemLiderancaSheet> createState() => _MensagemLiderancaSheetState();
}

class _MensagemLiderancaSheetState extends State<MensagemLiderancaSheet> {
  final _mensagem = TextEditingController();
  String? _erro;
  bool _enviando = false;
  bool _enviada = false;

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final erro = widget.viewModel.validarMensagemLideranca(_mensagem.text);
    if (erro != null) {
      setState(() => _erro = erro);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _enviando = true);
    final erroEnvio = await widget.enviar(_mensagem.text);
    if (!mounted) return;
    if (erroEnvio == null) {
      setState(() {
        _enviando = false;
        _enviada = true;
      });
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
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final cargo = widget.pessoa.chcaCargo?.trim();
    if (_enviada) return _confirmacao(context, strings);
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
          enabled: !_enviando,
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
        if (_enviando) const LinearProgressIndicator(),
        DialogSheet.acoes([
          TextButton(
            onPressed: _enviando ? null : () => Navigator.of(context).pop(),
            child: Text(strings.translate('cancelar')),
          ),
          FilledButton(
            key: const ValueKey('enviarMensagemLideranca'),
            onPressed: _enviando ? null : _enviar,
            child: Text(strings.translate('enviarMensagem')),
          ),
        ]),
      ],
    );
  }

  /// Mensagem enviada: confirmação no próprio sheet e "Fechar" (devolve `true`).
  Widget _confirmacao(BuildContext context, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      key: const ValueKey('mensagemLiderancaConfirmacao'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Icon(Icons.check_circle_outline, size: 48, color: scheme.primary),
        const SizedBox(height: 12),
        Text(strings.translate('mensagemLiderancaEnviada'), textAlign: TextAlign.center, style: textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          widget.pessoa.nome,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        DialogSheet.acoes([
          FilledButton(
            key: const ValueKey('fecharMensagemLideranca'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.translate('fechar')),
          ),
        ]),
      ],
    );
  }
}
