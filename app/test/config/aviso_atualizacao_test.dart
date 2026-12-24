import 'dart:async';

import 'package:app/config/aviso_atualizacao.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeLoja implements AtualizacaoLoja {
  _FakeLoja(this.estado);

  EstadoAtualizacao estado;
  int verificacoes = 0;
  int instalacoes = 0;
  Completer<bool>? download;

  @override
  Future<EstadoAtualizacao> verificar() async {
    verificacoes++;
    return estado;
  }

  @override
  Future<bool> baixar() => (download = Completer<bool>()).future;

  @override
  Future<void> instalar() async => instalacoes++;
}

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
  Future<void> montar(WidgetTester tester, _FakeLoja loja) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        builder: (context, child) => AvisoAtualizacao(loja: loja, child: child!),
        home: const Scaffold(body: Text('tela')),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem versão nova, não mostra a faixa', (tester) async {
    final loja = _FakeLoja(EstadoAtualizacao.nenhuma);
    await montar(tester, loja);

    expect(find.byKey(const ValueKey('avisoAtualizacao')), findsNothing);
    expect(find.text('tela'), findsOneWidget);
    expect(loja.verificacoes, 1);
  });

  testWidgets('versão nova: Atualizar baixa e, baixada, Reiniciar instala', (tester) async {
    final loja = _FakeLoja(EstadoAtualizacao.disponivel);
    await montar(tester, loja);
    expect(find.text('atualizacaoDisponivel'), findsOneWidget);

    await tester.tap(find.text('atualizar'));
    await tester.pump();
    expect(find.text('atualizacaoBaixando'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    loja.download!.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('atualizacaoBaixada'), findsOneWidget);
    expect(find.byIcon(Icons.close), findsNothing);

    await tester.tap(find.text('reiniciar'));
    await tester.pump();
    expect(loja.instalacoes, 1);
  });

  testWidgets('recusar o download volta a oferecer Atualizar', (tester) async {
    final loja = _FakeLoja(EstadoAtualizacao.disponivel);
    await montar(tester, loja);

    await tester.tap(find.text('atualizar'));
    await tester.pump();
    loja.download!.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('atualizacaoDisponivel'), findsOneWidget);
  });

  testWidgets('o X esconde a faixa; ao voltar ao app verifica de novo, sem mostrar', (tester) async {
    final loja = _FakeLoja(EstadoAtualizacao.disponivel);
    await montar(tester, loja);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(find.byKey(const ValueKey('avisoAtualizacao')), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(loja.verificacoes, 2);
    expect(find.byKey(const ValueKey('avisoAtualizacao')), findsNothing);
  });

  testWidgets('versão já baixada antes: oferece Reiniciar direto', (tester) async {
    await montar(tester, _FakeLoja(EstadoAtualizacao.baixada));
    expect(find.text('atualizacaoBaixada'), findsOneWidget);
    expect(find.text('reiniciar'), findsOneWidget);
  });

  test('fora do Android de release (testes, debug, iOS), a Play Store não é consultada', () async {
    expect(await AtualizacaoPlayStore().verificar(), EstadoAtualizacao.nenhuma);
  });
}
