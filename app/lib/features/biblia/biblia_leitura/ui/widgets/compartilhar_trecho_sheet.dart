import 'package:app/config/dependencies.dart';
import 'package:app/config/dialog_sheet.dart';
import 'package:app/config/ditado_sistema.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../moderacao/compartilhamento/repository/moderacao_texto_repository.dart';
import '../../../../moderacao/compartilhamento/use_case/mensagem_compartilhada_usecase.dart';

/// Conteúdo do sheet "Compartilhar" de um trecho: o trecho com a referência e uma mensagem opcional, digitada ou
/// ditada. O microfone do campo abre o ditado do sistema ([ditado], como na anotação) e acrescenta o que foi falado
/// ao fim do texto; sem ele (ex.: iOS), a dica aponta o microfone do teclado.
///
/// "Compartilhar" confere a mensagem na API ([mensagemUseCase], camadas 1 e 2 da moderação): recusada, o erro
/// aparece abaixo do campo e o sheet continua aberto; aceita (ou sem resposta da API), fecha o sheet e chama
/// [onCompartilhar] com o texto limpo.
///
/// A prévia é o trecho entre aspas com a referência; [previa] troca esse texto (ex.: oração, música).
class CompartilharTrechoSheet extends StatefulWidget {
  const CompartilharTrechoSheet({
    super.key,
    required this.texto,
    required this.referencia,
    required this.onCompartilhar,
    this.previa,
    this.mensagemUseCase,
    this.ditado = const DitadoSistemaAparelho(),
  });

  final String texto;
  final String referencia;

  /// Texto mostrado no lugar do trecho com a referência.
  final String? previa;
  final void Function(String mensagem) onCompartilhar;

  /// Conferência da mensagem; sem ela, compartilha o texto digitado sem conferir.
  final MensagemCompartilhadaUseCase? mensagemUseCase;

  /// Tela de ditado do sistema aberta pelo microfone do campo.
  final DitadoSistema ditado;

  /// Abre o sheet "Compartilhar" (o mesmo da leitura) para o [texto] com a [referencia]. Sem [mensagemUseCase], usa
  /// o repository registrado no `locator` (se houver).
  static Future<void> abrir(
    BuildContext context, {
    required String texto,
    required String referencia,
    required void Function(String mensagem) onCompartilhar,
    String? previa,
    MensagemCompartilhadaUseCase? mensagemUseCase,
    DitadoSistema ditado = const DitadoSistemaAparelho(),
  }) => DialogSheet.show<void>(
    context,
    titulo: AppLocalizations.of(context).translate('compartilhar'),
    conteudo: CompartilharTrechoSheet(
      texto: texto,
      referencia: referencia,
      onCompartilhar: onCompartilhar,
      previa: previa,
      mensagemUseCase: mensagemUseCase ?? _useCasePadrao(),
      ditado: ditado,
    ),
  );

  static MensagemCompartilhadaUseCase? _useCasePadrao() => locator.isRegistered<ModeracaoTextoRepository>()
      ? MensagemCompartilhadaUseCase(moderacaoTextoRepository: locator<ModeracaoTextoRepository>())
      : null;

  @override
  State<CompartilharTrechoSheet> createState() => _CompartilharTrechoSheetState();
}

class _CompartilharTrechoSheetState extends State<CompartilharTrechoSheet> {
  final _mensagem = TextEditingController();

  bool _ditadoDisponivel = false;
  bool _ditando = false;
  bool _verificando = false;

  /// Chave de tradução do erro mostrado abaixo do campo (recusa da moderação).
  String? _erro;

  @override
  void initState() {
    super.initState();
    widget.ditado.disponivel().then((disponivel) {
      if (mounted) setState(() => _ditadoDisponivel = disponivel);
    });
  }

  @override
  void dispose() {
    _mensagem.dispose();
    super.dispose();
  }

  /// Microfone: abre o ditado do sistema no idioma do app e põe o que foi falado no fim da mensagem.
  Future<void> _ditar() async {
    if (_ditando) return;
    setState(() => _ditando = true);
    final falado = await widget.ditado.ditar(
      idioma: Localizations.localeOf(context).toLanguageTag(),
      dica: AppLocalizations.of(context).translate('faleMensagem'),
    );
    if (!mounted) return;
    setState(() => _ditando = false);
    final texto = falado?.trim() ?? '';
    if (texto.isEmpty) return;
    final antes = _mensagem.text.trimRight();
    final runas = (antes.isEmpty ? texto : '$antes $texto').runes;
    final novo = String.fromCharCodes(runas.take(MensagemCompartilhadaUseCase.mensagemMaxima));
    _mensagem.value = TextEditingValue(
      text: novo,
      selection: TextSelection.collapsed(offset: novo.length),
    );
    if (_erro != null) setState(() => _erro = null);
  }

  Future<void> _compartilhar() async {
    if (_verificando) return;
    final useCase = widget.mensagemUseCase;
    var mensagem = _mensagem.text;
    if (useCase != null && mensagem.trim().isNotEmpty) {
      setState(() {
        _verificando = true;
        _erro = null;
      });
      final result = await useCase.verificar(mensagem);
      if (!mounted) return;
      switch (result) {
        case Ok(value: final limpo):
          mensagem = limpo;
        case Error(error: final error):
          setState(() {
            _verificando = false;
            _erro = error is HandledException ? error.message : kDefaultAppError;
          });
          return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onCompartilhar(mensagem);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('mensagemCompartilhar'),
          controller: _mensagem,
          autofocus: true,
          enabled: !_verificando,
          minLines: 3,
          maxLines: 6,
          maxLength: MensagemCompartilhadaUseCase.mensagemMaxima,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_erro != null) setState(() => _erro = null);
          },
          decoration: InputDecoration(
            labelText: strings.translate('mensagemOpcional'),
            // Sem o atalho do microfone, o do próprio teclado.
            helperText: _ditadoDisponivel ? null : strings.translate('dicaDitadoTeclado'),
            helperMaxLines: 2,
            border: const OutlineInputBorder(),
            alignLabelWithHint: true,
            suffixIcon: _ditadoDisponivel
                ? IconButton(
                    key: const ValueKey('compartilharDitar'),
                    tooltip: strings.translate('ditar'),
                    onPressed: _ditando || _verificando ? null : _ditar,
                    icon: const Icon(Icons.mic_none),
                  )
                : null,
          ),
        ),
        if (_erro case final erro?)
          Padding(
            key: const ValueKey('compartilharErro'),
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: scheme.error, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(strings.translate(erro), style: TextStyle(color: scheme.error)),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.2),
          child: SingleChildScrollView(
            child: Text(
              widget.previa ?? '"${widget.texto}" (${widget.referencia})',
              style: textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ),
        DialogSheet.acoes([
          OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('cancelar'))),
          FilledButton.icon(
            key: const ValueKey('compartilharEnviar'),
            onPressed: _verificando ? null : _compartilhar,
            icon: _verificando
                ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.share_outlined),
            label: Text(strings.translate('compartilhar')),
          ),
        ]),
      ],
    );
  }
}
