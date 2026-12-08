import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _TestLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<AppLocalizations> load(Locale locale) =>
      SynchronousFuture(AppLocalizations(locale: locale, translations: const []));

  @override
  bool shouldReload(_TestLocalizationsDelegate old) => false;
}

void main() {
  const opcoes = [OpcaoLista<int?>(null, 'Nenhum'), OpcaoLista<int?>(1, 'Gênesis'), OpcaoLista<int?>(2, 'Êxodo')];

  /// Monta um [CampoLista] com estado próprio; devolve as escolhas recebidas em [onChanged].
  Future<List<int?>> montar(
    WidgetTester tester, {
    int? inicial = 1,
    List<OpcaoLista<int?>> opcoes = opcoes,
    bool habilitado = true,
  }) async {
    final escolhas = <int?>[];
    var valor = inicial;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => CampoLista<int?>(
              rotulo: 'livro',
              valor: valor,
              opcoes: opcoes,
              onChanged: habilitado
                  ? (v) => setState(() {
                      escolhas.add(v);
                      valor = v;
                    })
                  : null,
            ),
          ),
        ),
      ),
    );
    return escolhas;
  }

  testWidgets('mostra o rótulo da opção marcada e abre a listagem com ela marcada', (tester) async {
    await montar(tester);
    expect(find.text('Gênesis'), findsOneWidget);
    expect(find.text('Êxodo'), findsNothing);

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsNWidgets(3));
    expect(find.byType(TextField), findsNothing, reason: 'poucas opções: sem busca');
    final marcada = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Gênesis'));
    expect(marcada.selected, isTrue);
    expect(find.descendant(of: find.widgetWithText(ListTile, 'Gênesis'), matching: find.byIcon(Icons.check)), findsOne);
  });

  testWidgets('escolher uma opção fecha a listagem e avisa, inclusive a opção nula', (tester) async {
    final escolhas = await montar(tester);

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Êxodo'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('Êxodo'), findsOneWidget);

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nenhum'));
    await tester.pumpAndSettle();

    expect(escolhas, [2, null]);
  });

  testWidgets('fechar pelo X ou repetir a opção atual não avisa', (tester) async {
    final escolhas = await montar(tester);

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Gênesis'));
    await tester.pumpAndSettle();

    expect(escolhas, isEmpty);
  });

  testWidgets('desabilitado não abre a listagem', (tester) async {
    await montar(tester, habilitado: false);
    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('com muitas opções filtra pela busca, sem diferenciar acentos', (tester) async {
    final muitas = [
      for (var i = 1; i <= ListaOpcoes.limiteBusca; i++) OpcaoLista<int?>(i, 'Livro $i'),
      const OpcaoLista<int?>(99, 'Êxodo'),
    ];
    final escolhas = await montar(tester, opcoes: muitas);

    await tester.tap(find.byType(CampoLista<int?>));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'exo');
    await tester.pumpAndSettle();

    expect(find.byType(ListTile), findsOneWidget);
    await tester.tap(find.text('Êxodo'));
    await tester.pumpAndSettle();
    expect(escolhas, [99]);
  });
}
