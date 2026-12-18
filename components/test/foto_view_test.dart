import 'package:components/components.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('FotoView mostra o título e, se houver, o texto', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: FotoView(url: 'https://s/a.jpg', titulo: 'Cartaz'),
      ),
    );
    expect(find.byType(Text), findsOneWidget);

    await tester.pumpWidget(const MaterialApp(home: FotoView(url: 'https://s/a.jpg')));
    expect(find.byType(Text), findsNothing, reason: 'sem título');

    await tester.pumpWidget(
      const MaterialApp(
        home: FotoView(url: 'https://s/a.jpg', titulo: 'Cartaz', texto: 'Traga a família'),
      ),
    );
    expect(find.text('Cartaz'), findsOneWidget);
    expect(find.text('Traga a família'), findsOneWidget);
    final foto = tester.getRect(find.byType(InteractiveViewer));
    final texto = tester.getRect(find.text('Traga a família'));
    expect(foto.contains(texto.topLeft) && foto.contains(texto.bottomRight), isTrue, reason: 'sobreposto à foto');
    expect(texto.top, greaterThan(foto.center.dy), reason: 'embaixo, sem cobrir o meio da foto');
  });
}
