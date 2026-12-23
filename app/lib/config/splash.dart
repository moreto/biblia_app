import 'package:material_ui/material_ui.dart';

/// Imagem do splash. As cópias do splash nativo (Android `drawable-nodpi/splash.jpg` e iOS `LaunchImage`) saem
/// desta mesma imagem.
const String kSplashImagem = 'assets/images/Splash.png';

/// Fundo enquanto a imagem não aparece: o tom escuro da imagem (o mesmo `splash_fundo` do Android e do iOS).
const Color kSplashFundo = Color(0xFF2B1D12);

/// Tempo mínimo do splash, contado desde a abertura do app, para a imagem ser vista mesmo quando o app carrega rápido
/// (ex.: offline). Se o carregamento demorar mais, o splash fica só o tempo do carregamento.
const Duration kSplashMinimo = Duration(seconds: 3);

/// Splash do app: a imagem ocupando a tela toda, desenhada logo no início do `main`, enquanto o app carrega as
/// configurações. Fica no lugar do splash nativo, que no Android 12+ mostra só o ícone do app.
class SplashApp extends StatelessWidget {
  const SplashApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: kSplashFundo,
      child: Image.asset(
        kSplashImagem,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        excludeFromSemantics: true,
        frameBuilder: (context, child, frame, sincrono) => sincrono
            ? child
            : AnimatedOpacity(
                opacity: frame == null ? 0 : 1,
                duration: const Duration(milliseconds: 250),
                child: child,
              ),
      ),
    );
  }
}
