import 'package:app/config/versao_preferencia.dart';
import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/data/model/biblia/versiculo_texto_model.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import 'package:app/features/biblia/busca_biblia/repository/busca_biblia_repository.dart';
import 'package:app/features/biblia/busca_biblia/ui/busca_biblia_view.dart';
import 'package:app/features/biblia/busca_biblia/ui/busca_biblia_viewmodel.dart';
import 'package:app/features/biblia/busca_biblia/use_case/busca_biblia_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _arc = VersaoModel(versaId: 1, versaCodigo: 'ARC', versaNome: 'Almeida');
const _nvi = VersaoModel(versaId: 2, versaCodigo: 'NVI', versaNome: 'Nova Versão Internacional');

VersiculoTextoModel _versiculo(int n, String texto) =>
    VersiculoTextoModel(versId: n, versNumero: n, versTexto: texto, livrId: 43, livrNome: 'João', capiNumero: 3);

class _FakeBusca implements BuscaBibliaRepository {
  final chamadas = <String>[];
  List<VersiculoTextoModel> Function(int offset) resposta = (_) => [_versiculo(16, 'Porque Deus amou o mundo')];

  @override
  Future<Result<List<VersiculoTextoModel>>> buscar(
    int versaId,
    String texto, {
    int? livrId,
    required int limite,
    required int offset,
  }) async {
    chamadas.add('$versaId|$texto|$livrId|$limite|$offset');
    return Result.ok(resposta(offset));
  }
}

class _FakeBibliaLeituraRepository implements BibliaLeituraRepository {
  @override
  Future<Result<List<VersaoModel>>> versoes() async => const Result.ok([_arc, _nvi]);

  @override
  Future<Result<List<LivroModel>>> livros() async =>
      const Result.ok([LivroModel(livrId: 43, testId: 2, livrNome: 'João', livrAbrev: 'Jo', livrCapituloCount: 21)]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVersaoPreferencia implements VersaoPreferencia {
  @override
  int? versaoId;

  @override
  void setVersaoId(int versaId) => versaoId = versaId;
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
  late _FakeBusca busca;
  late _FakeVersaoPreferencia preferencia;

  setUp(() {
    busca = _FakeBusca();
    preferencia = _FakeVersaoPreferencia()..versaoId = _nvi.versaId;
  });

  BuscaBibliaUseCase criarUseCase() => BuscaBibliaUseCase(
    buscaBibliaRepository: busca,
    bibliaLeituraUseCase: BibliaLeituraUseCase(
      bibliaLeituraRepository: _FakeBibliaLeituraRepository(),
      versaoPreferencia: preferencia,
    ),
  );

  group('BuscaBibliaUseCase', () {
    test('texto de 2 a 100 caracteres, sem os espaços das pontas', () async {
      final useCase = criarUseCase();
      expect(useCase.textoValido(' a '), isFalse);
      expect(useCase.textoValido('fé'), isTrue);
      expect(useCase.textoValido('x' * 101), isFalse);

      final invalido = await useCase.buscar(1, 'a');
      expect((invalido as Error).error, isA<HandledException>());
      expect(busca.chamadas, isEmpty);

      await useCase.buscar(1, '  amou ', livrId: 43);
      expect(busca.chamadas, ['1|amou|43|50|0']);
    });

    test('página cheia indica que há mais', () async {
      busca.resposta = (_) => List.generate(BuscaBibliaUseCase.tamanhoPagina, (i) => _versiculo(i + 1, 'luz'));
      final pagina = (await criarUseCase().buscar(1, 'luz') as Ok<PaginaBusca>).value;
      expect(pagina.temMais, isTrue);
    });

    test('trechos destaca as ocorrências sem diferenciar acentos e maiúsculas', () {
      final trechos = criarUseCase().trechos('Pela FÉ, a fe vence', 'fe');
      expect(trechos.where((t) => t.destaque).map((t) => t.texto), ['FÉ', 'fe']);
      expect(trechos.map((t) => t.texto).join(), 'Pela FÉ, a fe vence');
    });

    test('destino abre o versículo na versão da busca', () {
      expect(criarUseCase().destino(2, _versiculo(16, '')).toQuery(), {
        'versaId': '2',
        'livrId': '43',
        'capiNumero': '3',
        'versNumero': '16',
      });
    });
  });

  group('BuscaBibliaView', () {
    Future<void> montar(WidgetTester tester) async {
      final viewModel = BuscaBibliaViewmodel(buscaBibliaUseCase: criarUseCase());
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => BuscaBibliaView(viewModel: viewModel),
          ),
          GoRoute(
            path: Routes.bibliaLeitura,
            builder: (_, state) => Scaffold(body: Text('leitura ${state.uri.query}')),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('busca na versão da leitura e abre o versículo', (tester) async {
      await montar(tester);
      expect(find.text('buscaBiblia'), findsOneWidget);
      expect(find.text('buscaBibliaDica'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'amou');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(busca.chamadas, ['2|amou|null|50|0']);
      expect(find.text('João 3:16'), findsOneWidget);

      await tester.tap(find.text('João 3:16'));
      await tester.pumpAndSettle();
      expect(find.text('leitura versaId=2&livrId=43&capiNumero=3&versNumero=16'), findsOneWidget);
    });

    testWidgets('carregar mais traz a próxima página', (tester) async {
      busca.resposta = (offset) => offset == 0
          ? List.generate(BuscaBibliaUseCase.tamanhoPagina, (i) => _versiculo(i + 1, 'luz'))
          : [_versiculo(99, 'luz')];
      await montar(tester);
      await tester.enterText(find.byType(TextField), 'luz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('50+ versiculosEncontrados'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('carregarMais'),
        500,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
      );
      await tester.tap(find.text('carregarMais'));
      await tester.pumpAndSettle();
      expect(busca.chamadas.last, '2|luz|null|50|50');
      expect(find.text('carregarMais'), findsNothing);
    });

    testWidgets('texto curto avisa sem buscar', (tester) async {
      await montar(tester);
      await tester.enterText(find.byType(TextField), 'a');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('buscaTextoInvalido'), findsOneWidget);
      expect(busca.chamadas, isEmpty);
    });

    testWidgets('nenhum resultado mostra a mensagem', (tester) async {
      busca.resposta = (_) => const [];
      await montar(tester);
      await tester.enterText(find.byType(TextField), 'xyz');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('nenhumVersiculoEncontrado'), findsOneWidget);
    });
  });
}
