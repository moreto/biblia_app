import 'package:app/config/ditado_sistema.dart';
import 'package:app/features/biblia/biblia_leitura/ui/widgets/compartilhar_trecho_sheet.dart';
import 'package:app/features/moderacao/compartilhamento/repository/moderacao_texto_repository.dart';
import 'package:app/features/moderacao/compartilhamento/use_case/mensagem_compartilhada_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

/// API falsa: recusa textos com "feio", limpa espaços duplos; [erro] simula falha.
class _FakeModeracaoTexto implements ModeracaoTextoRepository {
  final chamadas = <String>[];
  Exception? erro;

  @override
  Future<Result<String>> verificar(String texto) async {
    chamadas.add(texto);
    if (erro case final e?) return Result.error(e);
    if (texto.contains('feio')) {
      return Result.error(HttpServiceException(message: 'textoNaoPermitido', code: 400));
    }
    return Result.ok(texto.replaceAll(RegExp(' +'), ' '));
  }
}

class _FakeDitado implements DitadoSistema {
  _FakeDitado({this.temDitado = true, this.falado});

  final bool temDitado;
  final String? falado;
  String? idioma;

  @override
  Future<bool> disponivel() async => temDitado;

  @override
  Future<String?> ditar({required String idioma, String? dica}) async {
    this.idioma = idioma;
    return falado;
  }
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
  group('MensagemCompartilhadaUseCase', () {
    late _FakeModeracaoTexto api;
    late MensagemCompartilhadaUseCase useCase;

    setUp(() {
      api = _FakeModeracaoTexto();
      useCase = MensagemCompartilhadaUseCase(moderacaoTextoRepository: api);
    });

    test('mensagem vazia não vai à API', () async {
      expect(await useCase.verificar('   '), isA<Ok<String>>().having((r) => r.value, 'value', ''));
      expect(api.chamadas, isEmpty);
    });

    test('aceita devolve o texto limpo pela API', () async {
      final result = await useCase.verificar('  Leia  isto ');
      expect((result as Ok<String>).value, 'Leia isto');
      expect(api.chamadas, ['Leia  isto']);
    });

    test('recusa da moderação vira o erro com a chave da API', () async {
      final result = await useCase.verificar('texto feio');
      expect((result as Error).error, isA<HandledException>().having((e) => e.message, 'm', 'textoNaoPermitido'));
    });

    test('acima de 500 caracteres é recusada sem chamar a API', () async {
      final result = await useCase.verificar('a' * 501);
      expect(
        (result as Error).error,
        isA<HandledException>().having((e) => e.message, 'm', 'mensagemCompartilharMuitoLonga'),
      );
      expect(api.chamadas, isEmpty);
    });

    test('sem resposta da API, 5xx ou outro 400 o compartilhamento segue com o texto digitado', () async {
      for (final erro in [
        HttpServiceException(message: 'semConexao'),
        HttpServiceException(message: 'erroGeralApi', code: 500),
        HttpServiceException(message: 'headerInvalido', code: 400),
      ]) {
        api.erro = erro;
        expect((await useCase.verificar(' oi ') as Ok<String>).value, 'oi');
      }
    });
  });

  group('CompartilharTrechoSheet', () {
    late _FakeModeracaoTexto api;
    late List<String> compartilhadas;

    setUp(() {
      api = _FakeModeracaoTexto();
      compartilhadas = [];
    });

    Future<void> abrir(WidgetTester tester, DitadoSistema ditado) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => CompartilharTrechoSheet.abrir(
                  context,
                  texto: 'Porque Deus amou o mundo',
                  referencia: 'João 3:16',
                  onCompartilhar: compartilhadas.add,
                  mensagemUseCase: MensagemCompartilhadaUseCase(moderacaoTextoRepository: api),
                  ditado: ditado,
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('mensagem recusada mostra o erro e mantém a folha; corrigida, compartilha o texto limpo', (
      tester,
    ) async {
      await abrir(tester, _FakeDitado(temDitado: false));
      await tester.enterText(find.byKey(const ValueKey('mensagemCompartilhar')), 'que texto feio');
      await tester.tap(find.byKey(const ValueKey('compartilharEnviar')));
      await tester.pumpAndSettle();

      expect(find.text('textoNaoPermitido'), findsOneWidget);
      expect(find.byKey(const ValueKey('mensagemCompartilhar')), findsOneWidget);
      expect(compartilhadas, isEmpty);

      await tester.enterText(find.byKey(const ValueKey('mensagemCompartilhar')), 'Lembrei  de você');
      await tester.pumpAndSettle();
      expect(find.text('textoNaoPermitido'), findsNothing, reason: 'editar limpa o erro');
      await tester.tap(find.byKey(const ValueKey('compartilharEnviar')));
      await tester.pumpAndSettle();

      expect(compartilhadas, ['Lembrei de você']);
      expect(find.byKey(const ValueKey('mensagemCompartilhar')), findsNothing);
    });

    testWidgets('sem mensagem compartilha sem chamar a API', (tester) async {
      await abrir(tester, _FakeDitado(temDitado: false));
      await tester.tap(find.byKey(const ValueKey('compartilharEnviar')));
      await tester.pumpAndSettle();
      expect(compartilhadas, ['']);
      expect(api.chamadas, isEmpty);
    });

    testWidgets('sem ditado do sistema mostra a dica do teclado e nenhum microfone', (tester) async {
      await abrir(tester, _FakeDitado(temDitado: false));
      expect(find.text('dicaDitadoTeclado'), findsOneWidget);
      expect(find.byKey(const ValueKey('compartilharDitar')), findsNothing);
    });

    testWidgets('microfone dita no idioma do app e acrescenta ao fim da mensagem', (tester) async {
      final ditado = _FakeDitado(falado: ' bom dia ');
      await abrir(tester, ditado);
      expect(find.text('dicaDitadoTeclado'), findsNothing);

      await tester.enterText(find.byKey(const ValueKey('mensagemCompartilhar')), 'Olá ');
      await tester.tap(find.byKey(const ValueKey('compartilharDitar')));
      await tester.pumpAndSettle();

      expect(ditado.idioma, 'en-US', reason: 'o idioma do app, não um fixo');
      final campo = tester.widget<TextField>(find.byKey(const ValueKey('mensagemCompartilhar')));
      expect(campo.controller!.text, 'Olá bom dia');
    });
  });
}
