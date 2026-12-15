import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Botão de ícone com o [tooltip].
  Finder botao(String tooltip) => find.ancestor(of: find.byTooltip(tooltip), matching: find.byType(IconButton));

  testWidgets('pílula suspensa: "Voltar", as ações e o botão de recolher, nessa ordem', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            optionButton1: ViewBottomAction(text: 'Ação 1', icon: Icons.add, onPressed: () {}),
            optionButton2: ViewBottomAction(text: 'Ação 2', icon: Icons.save, onPressed: () {}),
          ),
        ),
      ),
    );

    expect(find.byType(Material).evaluate().map((e) => (e.widget as Material).shape), contains(isA<StadiumBorder>()));
    final ordem = [
      'Voltar',
      'Ação 1',
      'Ação 2',
      'Ocultar ações inferiores',
    ].map((tooltip) => tester.getCenter(find.byTooltip(tooltip)).dx).toList();
    for (var i = 1; i < ordem.length; i++) {
      expect(ordem[i - 1], lessThan(ordem[i]));
    }
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(find.text('Ação 1'), findsNothing, reason: 'o nome fica só no tooltip');
  });

  testWidgets('a ação principal (optionButton2) fica em destaque', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            optionButton1: ViewBottomAction(text: 'Ação 1', icon: Icons.add, onPressed: () {}),
            optionButton2: ViewBottomAction(text: 'Ação 2', icon: Icons.save, onPressed: () {}),
          ),
        ),
      ),
    );

    final principal = tester.widget<IconButton>(botao('Ação 2'));
    final secundaria = tester.widget<IconButton>(botao('Ação 1'));
    expect(principal.style?.backgroundColor, isNotNull);
    expect(secundaria.style, isNull);
  });

  testWidgets('tocar numa ação chama o onPressed; "Voltar" fecha a tela', (tester) async {
    var tocou = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  body: const Text('tela'),
                  bottomNavigationBar: ViewBottomActions(
                    optionButton2: ViewBottomAction(text: 'Ação', icon: Icons.save, onPressed: () => tocou = true),
                  ),
                ),
              ),
            ),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Ação'));
    expect(tocou, isTrue);

    await tester.tap(find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('tela'), findsNothing);
  });

  testWidgets('can hide or disable individual custom actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            optionButton1: ViewBottomAction(text: 'Oculta', icon: Icons.add, onPressed: () {}, isVisible: false),
            optionButton2: const ViewBottomAction(text: 'Desabilitada', icon: Icons.save, isEnabled: false),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Oculta'), findsNothing);
    expect(tester.widget<IconButton>(botao('Desabilitada')).onPressed, isNull);
  });

  testWidgets('ação sem ícone mostra o nome', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            optionButton2: ViewBottomAction(text: 'Sem ícone', onPressed: () {}),
          ),
        ),
      ),
    );

    expect(find.text('Sem ícone'), findsOneWidget);
  });

  testWidgets('can hide the entire bottom action component', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(bottomNavigationBar: ViewBottomActions(isVisible: false))),
    );

    expect(find.byTooltip('Voltar'), findsNothing);
  });

  testWidgets('can collapse and expand the bottom actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            optionButton1: ViewBottomAction(text: 'Ação 1', icon: Icons.add, onPressed: () {}),
            optionButton2: ViewBottomAction(text: 'Ação 2', icon: Icons.save, onPressed: () {}),
          ),
        ),
      ),
    );

    expect(find.byTooltip('Voltar'), findsOneWidget);
    await tester.tap(find.byTooltip('Ocultar ações inferiores'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ação 1'), findsNothing);
    expect(find.byTooltip('Ação 2'), findsNothing);
    expect(find.byTooltip('Voltar'), findsNothing);

    await tester.tap(find.byTooltip('Exibir ações inferiores'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Ação 1'), findsOneWidget);
    expect(find.byTooltip('Ação 2'), findsOneWidget);
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('supports localized back and expansion labels', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: ViewBottomActions(
            backLabel: 'Back',
            hideActionsTooltip: 'Hide actions',
            showActionsTooltip: 'Show actions',
          ),
        ),
      ),
    );

    expect(find.byTooltip('Back'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Show actions'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);
  });
}
