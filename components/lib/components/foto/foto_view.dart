import 'package:material_ui/material_ui.dart';

import 'foto_remota.dart';

/// Foto em tela cheia (da [url], com cache em disco), com zoom por gesto.
class FotoView extends StatelessWidget {
  const FotoView({super.key, required this.url, required this.titulo});

  final String url;
  final String titulo;

  /// Abre por cima de tudo, inclusive dos sheets (navegador raiz).
  static Future<void> abrir(BuildContext context, String url, String titulo) =>
      Navigator.of(context, rootNavigator: true).push(
        PageRouteBuilder<void>(
          opaque: false,
          barrierColor: Colors.black,
          pageBuilder: (context, animation, secondaryAnimation) => FadeTransition(
            opacity: animation,
            child: FotoView(url: url, titulo: titulo),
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
        title: Text(titulo, style: const TextStyle(color: Colors.white)),
      ),
      body: SafeArea(
        top: false,
        child: InteractiveViewer(
          maxScale: 5,
          child: SizedBox.expand(
            child: Semantics(
              image: true,
              label: titulo,
              child: FotoRemota(
                url: url,
                fit: BoxFit.contain,
                carregando: const Center(child: CircularProgressIndicator(color: Colors.white)),
                erro: const Center(child: Icon(Icons.broken_image_outlined, color: Colors.white70, size: 64)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
