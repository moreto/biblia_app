import 'dart:io';

import 'package:app/config/app_config.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/config/tema_seletor.dart';
import 'package:app/config/theme_mode_button.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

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
  late AppConfig config;

  setUp(() {
    config = AppConfig();
  });

  Future<void> montar(WidgetTester tester, Widget child) async {
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: config,
        child: MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: Scaffold(appBar: AppBar(actions: [child])),
        ),
      ),
    );
  }

  testWidgets('o botão da AppBar oferece os quatro temas, inclusive o creme', (tester) async {
    await montar(tester, const ThemeModeButton());
    expect(find.byIcon(TemaApp.sistema.icone), findsOneWidget);

    await tester.tap(find.byTooltip('tema'));
    await tester.pumpAndSettle();
    for (final tema in TemaApp.values) {
      expect(find.text(tema.chave), findsOneWidget);
    }

    // A listagem abre no DialogBottomSheet, com o ícone de cada tema e o atual marcado.
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);

    await tester.tap(find.text('creme'));
    await tester.pumpAndSettle();
    expect(config.tema, TemaApp.creme);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byIcon(TemaApp.creme.icone), findsOneWidget);
  });

  testWidgets('o seletor de tema marca o atual e grava o escolhido', (tester) async {
    config.setTema(TemaApp.escuro);
    await montar(
      tester,
      Builder(
        builder: (context) => SizedBox(
          width: 320,
          child: TemaSeletor(selecionado: context.watch<AppConfig>().tema, onEscolher: config.setTema),
        ),
      ),
    );
    expect(tester.widget<SegmentedButton<TemaApp>>(find.byType(SegmentedButton<TemaApp>)).selected, {TemaApp.escuro});

    await tester.tap(find.text('creme'));
    await tester.pumpAndSettle();
    expect(config.tema, TemaApp.creme);
  });

  test('o botão de tema fica só na home e na dashboard', () {
    final telas = [
      for (final arquivo in Directory('lib/features').listSync(recursive: true).whereType<File>())
        if (arquivo.path.endsWith('.dart') && arquivo.readAsStringSync().contains('ThemeModeButton')) arquivo.path,
    ]..sort();
    expect(telas, ['lib/features/access/home/ui/home_view.dart', 'lib/features/dashboard/ui/dashboard_view.dart']);
  });
}
