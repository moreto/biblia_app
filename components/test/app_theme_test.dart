import 'package:components/components.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const aviso = 'Este texto contém um termo que não é permitido. Revise a mensagem antes de enviar de novo, por favor.';

  for (final (nome, tema) in [('claro', AppTheme.light), ('creme', AppTheme.creme), ('escuro', AppTheme.dark)]) {
    testWidgets('tema $nome: aviso de erro do campo quebra linha em vez de ser cortado', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: tema,
          home: const Scaffold(
            body: SizedBox(
              // A fonte dos testes (quadrados) é bem mais larga que a real: nesta largura o aviso ocupa ~3 linhas.
              width: 600,
              child: TextField(decoration: InputDecoration(errorText: aviso)),
            ),
          ),
        ),
      );

      final texto = tester.widget<Text>(find.text(aviso));
      expect(texto.maxLines, greaterThan(1));
      final linha = tester.renderObject<RenderParagraph>(find.text(aviso)).preferredLineHeight;
      expect(tester.getSize(find.text(aviso)).height, greaterThan(linha * 1.5), reason: 'ocupa mais de uma linha');
      expect(
        tester.renderObject<RenderParagraph>(find.text(aviso)).didExceedMaxLines,
        isFalse,
        reason: 'o aviso inteiro cabe',
      );
      expect(tester.takeException(), isNull);
    });

    for (final plataforma in [TargetPlatform.android, TargetPlatform.iOS]) {
      testWidgets('tema $nome: título da AppBar à esquerda (${plataforma.name})', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: tema.copyWith(platform: plataforma),
            home: Scaffold(
              appBar: AppBar(title: const Text('Título'), leading: const SizedBox.shrink()),
            ),
          ),
        );
        final appBar = tester.getRect(find.byType(AppBar));
        final titulo = tester.getRect(find.text('Título'));
        expect(titulo.center.dx, lessThan(appBar.center.dx), reason: 'não fica centralizado');
      });
    }
  }
}
