import 'package:app/config/anotacao_leitura.dart';
import 'package:app/config/marca_texto.dart';
import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/anotacoes/ui/minhas_anotacoes_view.dart';
import 'package:app/features/anotacoes/ui/minhas_anotacoes_viewmodel.dart';
import 'package:app/features/anotacoes/use_case/minhas_anotacoes_usecase.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const TagLeitura _fe = (id: 't1', nome: 'Fé', cor: CorTag.azul);
const TagLeitura _oracao = (id: 't2', nome: 'Oração', cor: CorTag.verde);

AnotacaoTrecho _anotacao(String id, String texto, DateTime em, {List<String> tags = const []}) =>
    (id: id, versIdInicio: 100, inicio: 0, versIdFim: 100, fim: 5, texto: texto, tags: tags, atualizadaEm: em);

class _FakeAnotacoes implements AnotacaoArmazenamento {
  final salvas = <String, List<AnotacaoTrecho>>{};
  List<TagLeitura> tagsSalvas = const [];

  @override
  Future<List<AnotacaoTrecho>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      salvas['$versaId:$livrId:$capiNumero'] ?? const [];

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<AnotacaoTrecho> anotacoes) async {
    final chave = '$versaId:$livrId:$capiNumero';
    anotacoes.isEmpty ? salvas.remove(chave) : salvas[chave] = anotacoes;
  }

  @override
  Future<List<CapituloVersao>> capitulos() async => [
    for (final chave in salvas.keys) ?capituloDaChave('x:$chave', 'x'),
  ];

  @override
  Future<List<TagLeitura>> tags() async => tagsSalvas;

  @override
  Future<void> salvarTags(List<TagLeitura> tags) async => tagsSalvas = tags;
}

class _FakeBibliaLeituraRepository implements BibliaLeituraRepository {
  bool falhar = false;

  @override
  Future<Result<List<VersaoModel>>> versoes() async => falhar
      ? Result.error(Exception('rede'))
      : const Result.ok([VersaoModel(versaId: 1, versaCodigo: 'ARC', versaNome: 'Almeida')]);

  @override
  Future<Result<List<LivroModel>>> livros() async => falhar
      ? Result.error(Exception('rede'))
      : const Result.ok([
          LivroModel(livrId: 19, testId: 1, livrNome: 'Salmos', livrAbrev: 'Sl', livrCapituloCount: 150),
          LivroModel(livrId: 43, testId: 2, livrNome: 'João', livrAbrev: 'Jo', livrCapituloCount: 21),
        ]);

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
  late _FakeBibliaLeituraRepository biblia;

  setUp(() {
    anotacoes = _FakeAnotacoes()
      ..tagsSalvas = const [_fe, _oracao]
      ..salvas['1:43:3'] = [
        _anotacao('a1', 'Porque Deus amou o mundo', DateTime.utc(2026, 12, 1), tags: ['t1']),
      ]
      ..salvas['1:19:23'] = [
        _anotacao('a2', 'O Senhor é meu pastor', DateTime.utc(2026, 12, 5), tags: ['t2']),
        _anotacao('a3', 'Nada me faltará', DateTime.utc(2026, 11, 1)),
      ];
    biblia = _FakeBibliaLeituraRepository();
  });

  MinhasAnotacoesUseCase criarUseCase() =>
      MinhasAnotacoesUseCase(anotacaoArmazenamento: anotacoes, bibliaLeituraRepository: biblia);

  group('MinhasAnotacoesUseCase', () {
    test('lista da mais recente para a mais antiga, com livro e versão', () async {
      final result = await criarUseCase().carregar();
      final valor = (result as Ok<MinhasAnotacoes>).value;
      expect(valor.itens.map((i) => i.anotacao.id), ['a2', 'a1', 'a3']);
      expect(valor.itens.first.livro, 'Salmos');
      expect(valor.itens.first.versao, 'ARC');
      expect(valor.tags, const [_fe, _oracao]);
    });

    test('sem livros e versões, mostra #livrId e sem versão', () async {
      biblia.falhar = true;
      final result = await criarUseCase().carregar();
      final item = (result as Ok<MinhasAnotacoes>).value.itens.first;
      expect(item.livro, '#19');
      expect(item.versao, '');
    });

    test('filtra por tag e por texto sem acentos (texto, livro e nome da tag)', () async {
      final useCase = criarUseCase();
      final valor = (await useCase.carregar() as Ok<MinhasAnotacoes>).value;
      ids(List<AnotacaoItem> l) => l.map((i) => i.anotacao.id).toList();

      expect(ids(useCase.filtrar(valor.itens, valor.tags, tagId: 't1')), ['a1']);
      expect(ids(useCase.filtrar(valor.itens, valor.tags, texto: 'SENHOR')), ['a2']);
      expect(ids(useCase.filtrar(valor.itens, valor.tags, texto: 'joao')), ['a1']);
      expect(ids(useCase.filtrar(valor.itens, valor.tags, texto: 'oracao')), ['a2']);
      expect(ids(useCase.filtrar(valor.itens, valor.tags, texto: 'faltara')), ['a3']);
      expect(useCase.quantidade(valor.itens, 't2'), 1);
    });

    test('excluir tira só a anotação do capítulo', () async {
      final useCase = criarUseCase();
      final valor = (await useCase.carregar() as Ok<MinhasAnotacoes>).value;
      await useCase.excluir(valor.itens.first);
      expect(anotacoes.salvas['1:19:23']!.map((a) => a.id), ['a3']);

      await useCase.excluir(valor.itens.last);
      expect(anotacoes.salvas.containsKey('1:19:23'), isFalse);
    });

    test('destino abre o capítulo na versão da anotação', () async {
      final useCase = criarUseCase();
      final valor = (await useCase.carregar() as Ok<MinhasAnotacoes>).value;
      expect(useCase.destino(valor.itens.first).toQuery(), {'versaId': '1', 'livrId': '19', 'capiNumero': '23'});
    });
  });

  group('MinhasAnotacoesView', () {
    Future<void> montar(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final viewModel = MinhasAnotacoesViewmodel(minhasAnotacoesUseCase: criarUseCase());
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => MinhasAnotacoesView(viewModel: viewModel),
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

    testWidgets('lista as anotações, filtra por tag e pela busca', (tester) async {
      await montar(tester);

      expect(find.text('minhasAnotacoes'), findsOneWidget);
      expect(find.text('Salmos 23 · ARC'), findsNWidgets(2));
      expect(find.text('Porque Deus amou o mundo'), findsOneWidget);
      expect(find.text('todos (3)'), findsOneWidget);

      await tester.tap(find.text('Fé (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Porque Deus amou o mundo'), findsOneWidget);
      expect(find.text('O Senhor é meu pastor'), findsNothing);

      await tester.tap(find.text('todos (3)'));
      await tester.enterText(find.byType(TextFormField), 'pastor');
      await tester.pumpAndSettle();
      expect(find.text('O Senhor é meu pastor'), findsOneWidget);
      expect(find.text('Nada me faltará'), findsNothing);
    });

    testWidgets('tocar abre a leitura no capítulo', (tester) async {
      await montar(tester);
      await tester.tap(find.text('Porque Deus amou o mundo'));
      await tester.pumpAndSettle();
      expect(find.text('leitura versaId=1&livrId=43&capiNumero=3'), findsOneWidget);
    });

    testWidgets('excluir pede confirmação e tira da lista', (tester) async {
      await montar(tester);
      await tester.tap(find.byTooltip('excluir').first);
      await tester.pumpAndSettle();
      expect(find.text('excluirAnotacao'), findsOneWidget);

      // o botão do aviso mostra o texto em maiúsculas
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();
      expect(find.text('O Senhor é meu pastor'), findsNothing);
      expect(anotacoes.salvas['1:19:23']!.map((a) => a.id), ['a3']);
    });

    testWidgets('sem anotações mostra a dica', (tester) async {
      anotacoes.salvas.clear();
      await montar(tester);
      expect(find.text('nenhumaAnotacao'), findsOneWidget);
    });
  });
}
