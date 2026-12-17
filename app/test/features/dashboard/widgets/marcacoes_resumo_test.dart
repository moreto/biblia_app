import 'package:app/config/marca_texto.dart';
import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import 'package:app/features/dashboard/widgets/marcacoes/ui/marcacoes_resumo_view.dart';
import 'package:app/features/dashboard/widgets/marcacoes/ui/marcacoes_resumo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/marcacoes/use_case/marcacoes_resumo_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show HighlightColor;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

MarcaTexto _marca(int versId, HighlightColor cor) => (versId: versId, inicio: 0, fim: 5, cor: cor);

/// Marcações por capítulo (`versaId:livrId:capiNumero`), na ordem em que foram marcados; [erro] faz a leitura falhar.
class _FakeMarcaTexto implements MarcaTextoArmazenamento {
  final porCapitulo = <String, List<MarcaTexto>>{
    '1:19:23': [_marca(19023001, HighlightColor.amarelo), _marca(19023001, HighlightColor.verde)],
    '1:20:3': const [],
    '1:43:3': [_marca(43003016, HighlightColor.amarelo)],
  };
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
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      porCapitulo['$versaId:$livrId:$capiNumero'] ?? const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Só livros e versões são usados (os nomes dos capítulos).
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
  late _FakeMarcaTexto marcas;

  setUp(() => marcas = _FakeMarcaTexto());

  MarcacoesResumoViewmodel criar() => MarcacoesResumoViewmodel(
    marcacoesResumoUseCase: MarcacoesResumoUseCase(
      marcaTextoArmazenamento: marcas,
      bibliaLeituraRepository: _FakeBibliaLeituraRepository(),
    ),
  );

  group('MarcacoesResumoViewmodel', () {
    test('resume: totais, por cor e o capítulo marcado por último primeiro (sem os vazios)', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      final resumo = viewModel.resumo!;
      expect((resumo.marcacoes, resumo.versiculos, resumo.capitulos), (3, 2, 2));
      expect(resumo.porCor, {HighlightColor.amarelo: 2, HighlightColor.verde: 1});
      expect(resumo.recentes.map((c) => '${c.livro} ${c.capitulo.capiNumero} ${c.versao}'), [
        'João 3 ARC',
        'Salmos 23 ARC',
      ]);
      expect(viewModel.destino(resumo.recentes.first).toQuery(), {'versaId': '1', 'livrId': '43', 'capiNumero': '3'});
    });

    test('mostra só os kRecentes capítulos, mas conta todos', () async {
      for (var c = 1; c <= 5; c++) {
        marcas.porCapitulo['1:1:$c'] = [_marca(1000000 + c, HighlightColor.azul)];
      }
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      final resumo = viewModel.resumo!;
      expect(resumo.capitulos, 7);
      expect(resumo.recentes.length, MarcacoesResumoUseCase.kRecentes);
      expect(resumo.recentes.first.livro, '#1');
    });

    test('erro ao atualizar mantém o resumo anterior', () async {
      final viewModel = criar();
      await Future<void>.delayed(Duration.zero);

      marcas.erro = Exception('falha');
      await viewModel.carregarCommand.execute();

      expect(viewModel.carregarCommand.error, isTrue);
      expect(viewModel.resumo?.marcacoes, 3);
    });
  });

  group('MarcacoesResumoView', () {
    Future<void> montar(WidgetTester tester, MarcacoesResumoViewmodel viewModel) async {
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => Scaffold(body: MarcacoesResumoView(viewModel: viewModel)),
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

    testWidgets('mostra título, totais e os capítulos marcados', (tester) async {
      await montar(tester, criar());

      expect(find.text('marcacoesTexto'), findsOneWidget);
      expect(find.text('marcacoes'), findsOneWidget);
      expect(find.text('versiculosMarcados'), findsOneWidget);
      expect(find.text('capitulosMarcados'), findsOneWidget);
      expect(find.text('João 3 · ARC'), findsOneWidget);
      expect(find.text('Salmos 23 · ARC'), findsOneWidget);
    });

    testWidgets('tocar num capítulo abre a leitura nele', (tester) async {
      await montar(tester, criar());
      await tester.tap(find.text('Salmos 23 · ARC'));
      await tester.pumpAndSettle();

      expect(find.text('leitura versaId=1&livrId=19&capiNumero=23'), findsOneWidget);
    });

    testWidgets('sem marcações mostra a mensagem de lista vazia', (tester) async {
      marcas.porCapitulo.clear();
      await montar(tester, criar());

      expect(find.text('nenhumaMarcacao'), findsOneWidget);
    });

    testWidgets('erro no primeiro carregamento mostra tentar novamente', (tester) async {
      marcas.erro = Exception('falha');
      await montar(tester, criar());

      expect(find.text('tentarNovamente'), findsOneWidget);
    });
  });
}
