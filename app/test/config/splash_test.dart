import 'package:app/config/splash.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('o splash mostra a imagem ocupando a tela toda', (tester) async {
    await tester.pumpWidget(const SplashApp());

    final imagem = tester.widget<Image>(find.byType(Image));
    expect((imagem.image as AssetImage).assetName, kSplashImagem);
    expect(imagem.fit, BoxFit.cover);
    expect(tester.getSize(find.byType(Image)), tester.view.physicalSize / tester.view.devicePixelRatio);
  });
}
