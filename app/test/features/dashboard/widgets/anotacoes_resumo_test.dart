import 'package:app/config/anotacao_leitura.dart';
import 'package:app/config/marca_texto.dart';
import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/anotacoes/use_case/minhas_anotacoes_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/dashboard/widgets/anotacoes/ui/anotacoes_resumo_view.dart';
import 'package:app/features/dashboard/widgets/anotacoes/ui/anotacoes_resumo_viewmodel.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

AnotacaoTrecho _nota(String id, String texto, DateTime em, {List<String> tags = const []}) =>
    (id: id, versIdInicio: 1, inicio: 0, versIdFim: 1, fim: 5, texto: texto, tags: tags, atualizadaEm: em);

/// Anotações por capítulo (`versaId:livrId:capiNumero`); [erro] faz a leitura falhar.
class _FakeAnotacoes implements AnotacaoArmazenamento {
  final porCapitulo = <String, List<AnotacaoTrecho>>{
    '1:19:23': [
      _nota('a1', 'O Senhor é o meu pastor', DateTime(2026, 11, 18), tags: ['t1']),
    ],
    '1:43:3': [
      _nota('a2', 'Nascer de novo', DateTime(2026, 11, 20)),
      _nota('a3', 'Deus amou o mundo', DateTime(2026, 11, 19)),
    ],
  };
  List<TagLeitura> lista = const [(id: 't1', nome: 'Fé', cor: CorTag.azul), (id: 't2', nome: 'Amor', cor: CorTag.rosa)];
  Exception? erro;

  @override
  Future<List<CapituloVersao>> capitulos() async {
    final e = erro;
    if (e != null) throw e;
    return [
      for (final chave in porCapitulo.keys)
        if (chave.split(':').map(int.parse).toList() case [final v, final l, final c])
          (versaId: v, livrId: l, capiNumero: c),
    ];
  }

  @override
  Future<List<AnotacaoTrecho>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      porCapitulo['$versaId:$livrId:$capiNumero'] ?? const [];

  @override
  Future<List<TagLeitura>> tags() async => lista;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Só livros e versões são usados (os nomes das anotações).
class _FakeBibliaLeituraRepository implements BibliaLeituraRepository {
  @override
  Future<Result<List<LivroModel>>> livros() async => const Result.ok([
    LivroModel(livrId: 19, testId: 1, livrNome: 'Salmos', livrAbrev: 'Sl', livrCapituloCount: 150),
    LivroModel(livrId: 43, testId: 2, livrNome: 'João', livrAbrev: 'Jo', livrCapituloCount: 21),
  ]);

  @override
  Future<Result<List<VersaoModel>>> versoes() async =>
      const Result.ok([VersaoModel(versaId: 1, versaCodigo: 'ARC', versaNome: 'Almeida Revista e Corrigida')]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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
  late _FakeAnotacoes anotacoes;

  setUp(() => anotacoes = _FakeAnotacoes());

  AnotacoesResumoViewmodel criar() => AnotacoesResumoViewmodel(
    minhasAnotacoesUseCase: MinhasAnotacoesUseCase(
      anotacaoArmazenamento: anotacoes,
      bibliaLeituraRepository: _FakeBibliaLeituraRepository(),
    ),
  );

  group('AnotacoesResumoViewmodel', () {
    test('resume: totais e as mais recentes primeiro', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      final resumo = viewModel.resumo!;
      expect((resumo.anotacoes, resumo.tags, resumo.capitulos), (3, 2, 2));
      expect(resumo.recentes.map((i) => i.anotacao.id), ['a2', 'a3']);
      expect(viewModel.destino(resumo.recentes.first).toQuery(), {'versaId': '1', 'livrId': '43', 'capiNumero': '3'});
    });

    test('erro ao atualizar mantém o resumo anterior', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      anotacoes.erro = Exception('falha');
      await viewModel.carregarCommand.execute();

      expect(viewModel.carregarCommand.error, isTrue);
      expect(viewModel.resumo?.anotacoes, 3);
    });
  });

  group('AnotacoesResumoView', () {
    Future<void> montar(WidgetTester tester, AnotacoesResumoViewmodel viewModel) async {
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => Scaffold(body: AnotacoesResumoView(viewModel: viewModel)),
          ),
          GoRoute(
            path: Routes.minhasAnotacoes,
            builder: (_, _) => const Scaffold(body: Text('tela de anotações')),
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

    testWidgets('mostra título, totais e as anotações mais recentes', (tester) async {
      await montar(tester, criar());

      expect(find.text('minhasAnotacoes'), findsOneWidget);
      expect(find.text('anotacoes'), findsOneWidget);
      expect(find.text('tags'), findsOneWidget);
      expect(find.text('capitulosAnotados'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('João 3 · ARC'), findsNWidgets(2));
      expect(find.text('Nascer de novo'), findsOneWidget);
      expect(find.text('O Senhor é o meu pastor'), findsNothing);
    });

    testWidgets('tocar no card abre Minhas anotações', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.text('minhasAnotacoes'));
      await tester.pumpAndSettle();

      expect(find.text('tela de anotações'), findsOneWidget);
    });

    testWidgets('tocar numa anotação abre a leitura no capítulo dela', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.text('Nascer de novo'));
      await tester.pumpAndSettle();

      expect(find.text('leitura versaId=1&livrId=43&capiNumero=3'), findsOneWidget);
    });

    testWidgets('sem anotações mostra a mensagem de lista vazia', (tester) async {
      anotacoes.porCapitulo.clear();
      await montar(tester, criar());

      expect(find.text('nenhumaAnotacao'), findsOneWidget);
    });

    testWidgets('erro no primeiro carregamento mostra tentar novamente', (tester) async {
      anotacoes.erro = Exception('falha');
      await montar(tester, criar());

      expect(find.text('tentarNovamente'), findsOneWidget);
    });
  });
}
