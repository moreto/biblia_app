import 'package:app/config/icons_map.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/config/tema_preferencia.dart';
import 'package:app/features/access/apresentacao/repository/apresentacao_repository.dart';
import 'package:app/features/access/apresentacao/ui/apresentacao_view.dart';
import 'package:app/features/access/apresentacao/ui/apresentacao_viewmodel.dart';
import 'package:app/features/access/apresentacao/use_case/apresentacao_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// Marcação em memória; [erro] faz a leitura e a gravação falharem.
class _FakeApresentacaoRepository implements ApresentacaoRepository {
  _FakeApresentacaoRepository({this.marcada = false});

  bool marcada;
  bool erro = false;

  @override
  Future<bool> vista() async {
    if (erro) throw Exception('storage');
    return marcada;
  }

  @override
  Future<void> marcarVista() async {
    if (erro) throw Exception('storage');
    marcada = true;
  }
}

/// Tema em memória.
class _FakeTemaPreferencia implements TemaPreferencia {
  @override
  TemaApp tema = TemaApp.sistema;

  @override
  void setTema(TemaApp tema) => this.tema = tema;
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
  group('ApresentacaoUseCase', () {
    test('pendente enquanto não foi vista; concluir grava e deixa de estar pendente', () async {
      final repository = _FakeApresentacaoRepository();
      final useCase = ApresentacaoUseCase(apresentacaoRepository: repository, usuarioLogado: () => false);
      expect(useCase.pendente, isFalse, reason: 'antes de carregar');

      await useCase.carregar();
      expect(useCase.pendente, isTrue);

      await useCase.concluir();
      expect(useCase.pendente, isFalse);
      expect(repository.marcada, isTrue);
    });

    test('já vista não fica pendente', () async {
      final useCase = ApresentacaoUseCase(
        apresentacaoRepository: _FakeApresentacaoRepository(marcada: true),
        usuarioLogado: () => false,
      );
      await useCase.carregar();
      expect(useCase.pendente, isFalse);
    });

    test('erro de leitura não mostra a apresentação; erro de gravação não impede concluir', () async {
      final repository = _FakeApresentacaoRepository()..erro = true;
      final useCase = ApresentacaoUseCase(apresentacaoRepository: repository, usuarioLogado: () => false);
      await useCase.carregar();
      expect(useCase.pendente, isFalse);

      expect(await useCase.concluir(), isA<Object>());
      expect(useCase.pendente, isFalse);
    });

    test('sem login termina com a tela de conta; logado, só os recursos', () {
      final semLogin = ApresentacaoUseCase(
        apresentacaoRepository: _FakeApresentacaoRepository(),
        usuarioLogado: () => false,
      );
      expect(semLogin.mostrarCriarConta, isTrue);
      expect(semLogin.slides.last, same(ApresentacaoUseCase.conta));

      final logado = ApresentacaoUseCase(
        apresentacaoRepository: _FakeApresentacaoRepository(),
        usuarioLogado: () => true,
      );
      expect(logado.mostrarCriarConta, isFalse);
      expect(logado.slides, ApresentacaoUseCase.recursos);
    });

    test('o tema só é oferecido com a preferência; escolher grava o modo', () {
      final semPreferencia = ApresentacaoUseCase(apresentacaoRepository: _FakeApresentacaoRepository());
      expect(semPreferencia.mostrarTema, isFalse);
      expect(semPreferencia.tema, TemaApp.sistema);

      final preferencia = _FakeTemaPreferencia();
      final useCase = ApresentacaoUseCase(
        apresentacaoRepository: _FakeApresentacaoRepository(),
        temaPreferencia: preferencia,
      );
      expect(useCase.mostrarTema, isTrue);
      useCase.escolherTema(TemaApp.creme);
      expect(preferencia.tema, TemaApp.creme);
      expect(useCase.tema, TemaApp.creme);
    });

    test('ícones das telas estão mapeados', () {
      for (final slide in [...ApresentacaoUseCase.recursos, ApresentacaoUseCase.conta]) {
        expect(IconsMap.mdiIcons[slide.icone], isNotNull, reason: slide.icone);
      }
    });
  });

  group('ApresentacaoView', () {
    late _FakeApresentacaoRepository repository;
    late _FakeTemaPreferencia temaPreferencia;

    Future<void> montar(WidgetTester tester, {bool logado = false}) async {
      repository = _FakeApresentacaoRepository();
      temaPreferencia = _FakeTemaPreferencia();
      final useCase = ApresentacaoUseCase(
        apresentacaoRepository: repository,
        temaPreferencia: temaPreferencia,
        usuarioLogado: () => logado,
      );
      await useCase.carregar();

      final router = GoRouter(
        initialLocation: Routes.apresentacao,
        routes: [
          GoRoute(
            path: Routes.apresentacao,
            builder: (context, state) =>
                ApresentacaoView(viewModel: ApresentacaoViewmodel(apresentacaoUseCase: useCase)),
          ),
          GoRoute(path: Routes.home, builder: (context, state) => const Text('telaHome')),
          GoRoute(path: Routes.registro, builder: (context, state) => const Text('telaRegistro')),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> avancarAteOFim(WidgetTester tester) async {
      while (find.text('proximo').evaluate().isNotEmpty) {
        await tester.tap(find.text('proximo'));
        await tester.pumpAndSettle();
      }
    }

    testWidgets('mostra a primeira tela e avança com "Próximo"', (tester) async {
      await montar(tester);
      expect(find.text('apresentacaoBoasVindas'), findsOneWidget);
      expect(find.text('apresentacaoBoasVindasTexto'), findsOneWidget);
      expect(find.text('pular'), findsOneWidget);

      await tester.tap(find.text('proximo'));
      await tester.pumpAndSettle();
      expect(find.text('apresentacaoLeitura'), findsOneWidget);
    });

    testWidgets('a primeira tela escolhe o tema; as outras não mostram a escolha', (tester) async {
      await montar(tester);
      expect(find.text('tema'), findsOneWidget);
      expect(find.byType(SegmentedButton<TemaApp>), findsOneWidget);

      for (final chave in ['sistema', 'claro', 'creme', 'escuro']) {
        expect(find.text(chave), findsOneWidget);
      }
      await tester.tap(find.text('creme'));
      await tester.pumpAndSettle();
      expect(temaPreferencia.tema, TemaApp.creme);
      final selecionado = tester.widget<SegmentedButton<TemaApp>>(find.byType(SegmentedButton<TemaApp>)).selected;
      expect(selecionado, {TemaApp.creme});

      await tester.tap(find.text('proximo'));
      await tester.pumpAndSettle();
      expect(find.byType(SegmentedButton<TemaApp>), findsNothing);
    });

    testWidgets('pular grava a marcação e vai para a home', (tester) async {
      await montar(tester);
      await tester.tap(find.text('pular'));
      await tester.pumpAndSettle();

      expect(repository.marcada, isTrue);
      expect(find.text('telaHome'), findsOneWidget);
    });

    testWidgets('sem login, a última tela oferece criar conta ou explorar', (tester) async {
      await montar(tester);
      await avancarAteOFim(tester);

      expect(find.text('apresentacaoConta'), findsOneWidget);
      // Fica invisível (mantém o espaço) e desabilitado.
      expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'pular')).onPressed, isNull);
      expect(find.text('explorarApp'), findsOneWidget);

      await tester.tap(find.text('criarConta'));
      await tester.pumpAndSettle();
      expect(repository.marcada, isTrue);
      expect(find.text('telaRegistro'), findsOneWidget);
    });

    testWidgets('logado, a última tela só tem "Começar"', (tester) async {
      await montar(tester, logado: true);
      await avancarAteOFim(tester);

      expect(find.text(ApresentacaoUseCase.recursos.last.titulo), findsOneWidget);
      expect(find.text('criarConta'), findsNothing);

      await tester.tap(find.text('comecar'));
      await tester.pumpAndSettle();
      expect(repository.marcada, isTrue);
      expect(find.text('telaHome'), findsOneWidget);
    });
  });
}
