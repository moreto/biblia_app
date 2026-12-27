import 'package:components/components.dart';
import 'package:components/components/button/button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> abrir(WidgetTester tester, Size tela) async {
    tester.view.physicalSize = tela;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => DialogBottomSheetWarning(
                  dialogWarning: DialogWarning(
                    title: 'Excluir anotação',
                    description: 'Uma anotação com um texto comprido o bastante para ocupar mais de uma linha.',
                    titleButtonPrimary: 'Excluir',
                    titleButtonSecondary: 'Cancelar',
                    typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
                    statusDialog: DialogBottomSheetStatus.statusCritical,
                  ),
                ).showModal(context),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  /// Os dois botões ficam dentro do sheet, lado a lado.
  void confereBotoes(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    final sheet = tester.getRect(find.byType(DialogBottomSheetWarningBody));
    final botoes = find.byType(Button);
    expect(botoes, findsNWidgets(2));
    final cancelar = tester.getRect(botoes.first);
    final excluir = tester.getRect(botoes.last);
    for (final botao in [cancelar, excluir]) {
      expect(botao.left, greaterThanOrEqualTo(sheet.left));
      expect(botao.right, lessThanOrEqualTo(sheet.right));
    }
    expect(cancelar.right, lessThan(excluir.left));
  }

  testWidgets('no iPad (sheet mais estreito que a tela) os botões não saem do sheet', (tester) async {
    await abrir(tester, const Size(1024, 1366));
    final sheet = tester.getRect(find.byType(DialogBottomSheetWarningBody));
    expect(sheet.width, lessThan(1024));
    confereBotoes(tester);
  });

  testWidgets('num celular estreito o texto e os botões cabem no sheet', (tester) async {
    await abrir(tester, const Size(320, 640));
    confereBotoes(tester);
  });
}
