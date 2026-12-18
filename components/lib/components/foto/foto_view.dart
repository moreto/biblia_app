import 'package:material_ui/material_ui.dart';

import 'foto_remota.dart';

/// Foto em tela cheia (da [url], com cache em disco), com zoom por gesto. Com [texto], a legenda fica
/// pequena, sobreposta à foto. Sem [titulo], a barra de cima mostra só o botão de voltar.
class FotoView extends StatelessWidget {
  const FotoView({super.key, required this.url, this.titulo, this.texto});

  final String url;
  final String? titulo;
  final String? texto;

  /// Abre por cima de tudo, inclusive dos sheets (navegador raiz).
  static Future<void> abrir(BuildContext context, String url, {String? titulo, String? texto}) =>
      Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          opaque: false,
          barrierColor: Colors.black,
          pageBuilder: (context, animation, secondaryAnimation) => FadeTransition(
            opacity: animation,
            child: FotoView(url: url, titulo: titulo, texto: texto),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: switch (titulo) {
          final titulo? => Text(titulo, style: const TextStyle(color: Colors.white)),
          null => null,
        },
      ),
      body: SafeArea(
        top: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            InteractiveViewer(
              maxScale: 5,
              child: SizedBox.expand(
                child: Semantics(
                  image: true,
                  label: titulo ?? texto,
                  child: FotoRemota(
                    url: url,
                    fit: BoxFit.contain,
                    carregando: const Center(child: CircularProgressIndicator(color: Colors.white)),
                    erro: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70, size: 64)),
                  ),
                ),
              ),
            ),
            if (texto case final texto? when texto.isNotEmpty)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Center(
                  child: DecoratedBox(
                    // fundo escuro: legível também sobre foto clara
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(8)),
                    child: ConstrainedBox(
                      // texto longo (ou fonte grande) rola, sem cobrir a foto
                      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.3),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Text(
                          texto,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
