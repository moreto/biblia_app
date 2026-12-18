import 'dart:typed_data';

import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart' show FotoRemota;
import 'package:material_ui/material_ui.dart';

import '../../use_case/comunidade_evento_usecase.dart';

/// Texto opcional de uma imagem do evento: ao enviar ([enviar], com a imagem escolhida) ou depois ([editar], com a já
/// enviada). Devolve o texto (pode ser vazio) ou nulo em "Cancelar"/X.
class EventoImagemTextoSheet extends StatefulWidget {
  const EventoImagemTextoSheet._({this.bytes, this.url, this.texto, required this.acao});

  final Uint8List? bytes;
  final String? url;
  final String? texto;

  /// Chave de tradução do botão principal.
  final String acao;

  static Future<String?> enviar(BuildContext context, Uint8List bytes) => DialogSheet.show<String>(
    context,
    titulo: AppLocalizations.of(context).translate('eventoAdicionarImagem'),
    isDismissible: false,
    conteudo: EventoImagemTextoSheet._(bytes: bytes, acao: 'enviar'),
  );

  static Future<String?> editar(BuildContext context, {String? url, String? texto}) => DialogSheet.show<String>(
    context,
    titulo: AppLocalizations.of(context).translate('eventoImagemTexto'),
    isDismissible: false,
    conteudo: EventoImagemTextoSheet._(url: url, texto: texto, acao: 'salvar'),
  );

  @override
  State<EventoImagemTextoSheet> createState() => _EventoImagemTextoSheetState();
}

class _EventoImagemTextoSheetState extends State<EventoImagemTextoSheet> {
  late final _controller = TextEditingController(text: widget.texto);

  static const _altura = 160.0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final quebrada = Icon(Icons.broken_image_outlined, color: Theme.of(context).colorScheme.onSurfaceVariant);
    final imagem = switch ((widget.bytes, widget.url)) {
      (final bytes?, _) => Image.memory(
        bytes,
        fit: BoxFit.contain,
        // decodifica no tamanho do preview: a foto original pode ter dezenas de megapixels
        cacheHeight: (_altura * MediaQuery.devicePixelRatioOf(context)).round(),
        errorBuilder: (_, _, _) => quebrada,
      ),
      (_, final url?) => FotoRemota(url: url, fit: BoxFit.contain, erro: quebrada),
      _ => null,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (imagem != null) SizedBox(height: _altura, child: imagem),
        const SizedBox(height: 12),
        TextField(
          key: const Key('eventoImagemTexto'),
          controller: _controller,
          minLines: 2,
          maxLines: 5,
          maxLength: ComunidadeEventoUseCase.imagemTextoMax,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: strings.translate('eventoImagemTextoOpcional'),
            border: const OutlineInputBorder(),
          ),
        ),
        DialogSheet.acoes([
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('cancelar'))),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_controller.text),
            child: Text(strings.translate(widget.acao)),
          ),
        ]),
      ],
    );
  }
}
