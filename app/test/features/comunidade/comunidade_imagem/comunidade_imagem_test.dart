import 'package:app/config/seletor_arquivo.dart';
import 'package:app/data/model/comunidade/comunidade_imagem_model.dart';
import 'package:app/data/model/comunidade/comunidade_local_model.dart';
import 'package:app/data/model/plano/plano_model.dart';
import 'package:app/features/comunidade/comunidade_imagem/repository/comunidade_imagem_repository.dart';
import 'package:app/features/comunidade/comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import 'package:app/features/comunidade/comunidade_imagem/ui/widgets/comunidade_imagens_secao.dart';
import 'package:app/features/comunidade/comunidade_imagem/use_case/comunidade_imagem_usecase.dart';
import 'package:app/features/comunidade/comunidade_lista/ui/widgets/comunidade_card.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show FotoView;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

final _jpeg = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0, 0, 0x10]);
final _pdf = Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]);

class _FakeRepository implements ComunidadeImagemRepository {
  _FakeRepository({this.gerencia = true, this.limite, List<ComunidadeImagemModel> imagens = const []})
    : imagens = [...imagens];

  bool gerencia;
  int? limite;
  List<ComunidadeImagemModel> imagens;
  Exception? erro;
  Exception? erroEnvio;
  final enviadas = <(int, String, String?)>[];
  final capas = <(int, bool)>[];
  final textos = <(int, String)>[];
  final excluidas = <int>[];

  @override
  Future<Result<ComunidadeImagensModel>> listar(int comuId) async => erro == null
      ? Result.ok(ComunidadeImagensModel(gerencia: gerencia, limite: limite, imagens: [...imagens]))
      : Result.error(erro!);

  @override
  Future<Result<ComunidadeImagemModel>> enviar(
    int comuId, {
    required String tipo,
    required Uint8List bytes,
    String? texto,
  }) async {
    if (erroEnvio != null) return Result.error(erroEnvio!);
    enviadas.add((comuId, tipo, texto));
    final nova = ComunidadeImagemModel(cimaId: 50 + enviadas.length, comuId: comuId, texto: texto);
    imagens.add(nova);
    return Result.ok(nova);
  }

  @override
  Future<Result<void>> definirCapa(int cimaId, {required bool capa}) async {
    capas.add((cimaId, capa));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> alterarTexto(int cimaId, String texto) async {
    textos.add((cimaId, texto));
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> excluir(int cimaId) async {
    excluidas.add(cimaId);
    imagens.removeWhere((i) => i.cimaId == cimaId);
    return const Result.ok(null);
  }
}

class _FakeSeletor implements SeletorArquivo {
  _FakeSeletor(this.bytes, {this.tamanho, this.erroCamera});

  final Uint8List? bytes;
  final int? tamanho;
  final Exception? erroCamera;
  int fotos = 0;

  ArquivoEscolhido? get _arquivo {
    final conteudo = bytes;
    return conteudo == null ? null : (nome: 'IMG_1.jpg', tamanho: tamanho, ler: () async => conteudo);
  }

  @override
  Future<ArquivoEscolhido?> escolher({required bool imagem}) async => _arquivo;

  @override
  Future<ArquivoEscolhido?> tirarFoto({bool frontal = false}) async {
    fotos++;
    if (erroCamera != null) throw erroCamera!;
    return _arquivo;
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

const _capa = ComunidadeImagemModel(cimaId: 1, comuId: 7, capa: true, texto: 'Fachada', url: 'https://s/1.jpg');
const _outra = ComunidadeImagemModel(cimaId: 2, comuId: 7);

void main() {
  ComunidadeImagemUseCase useCase(_FakeRepository repository, [SeletorArquivo? seletor]) =>
      ComunidadeImagemUseCase(comunidadeImagemRepository: repository, seletorArquivo: seletor);

  String erroDe(Result result) => ((result as Error).error as HandledException).message;

  group('modelos', () {
    test('fromJson lê gerencia, capa, texto e url; texto vazio vira nulo', () {
      final dados = ComunidadeImagensModel.fromJson({
        'gerencia': true,
        'imagens': [
          {'cimaId': '1', 'comuId': 7, 'cimaCapa': true, 'cimaTexto': ' Fachada ', 'url': 'u'},
          {'cima_id': 2, 'comu_id': 7, 'cima_texto': ' '},
        ],
      });
      expect(dados.gerencia, isTrue);
      expect(dados.limite, isNull, reason: 'sem o campo: sem limite');
      expect(ComunidadeImagensModel.fromJson({'imagensLimite': 3}).limite, 3);
      expect(dados.imagens.map((i) => (i.cimaId, i.capa, i.texto, i.url)), [
        (1, true, 'Fachada', 'u'),
        (2, false, null, null),
      ]);
      expect(ComunidadeLocalModel.fromJson({'comuId': 1, 'comuNome': 'A', 'capaUrl': 'u'}).capaUrl, 'u');
    });
  });

  group('ComunidadeImagemUseCase', () {
    test('limite do plano: nulo é sem limite; 0, indisponível', () {
      const tres = [ComunidadeImagemModel(cimaId: 1, comuId: 7), ComunidadeImagemModel(cimaId: 2, comuId: 7)];
      expect(ComunidadeImagemUseCase.noLimite(const ComunidadeImagensModel(limite: 3, imagens: tres)), isFalse);
      expect(ComunidadeImagemUseCase.noLimite(const ComunidadeImagensModel(limite: 2, imagens: tres)), isTrue);
      expect(ComunidadeImagemUseCase.noLimite(const ComunidadeImagensModel(limite: 0)), isTrue);
      expect(ComunidadeImagemUseCase.noLimite(const ComunidadeImagensModel(imagens: tres)), isFalse);
      expect(kPlanoRecursosComunidade, contains(kPlanoRecursoImagensComunidade));
    });

    test('envia a imagem com o texto limpo; desistir da escolha ou do texto não envia', () async {
      final repository = _FakeRepository();
      final result = await useCase(repository, _FakeSeletor(_jpeg)).adicionar(7, pedirTexto: (_) async => ' Oi ');
      expect((result as Ok<ComunidadeImagemModel?>).value, isNotNull);
      expect(repository.enviadas, [(7, 'image/jpeg', 'Oi')]);

      await useCase(repository, _FakeSeletor(_jpeg)).adicionar(7, pedirTexto: (_) async => null);
      await useCase(repository, _FakeSeletor(null)).adicionar(7);
      expect(repository.enviadas, hasLength(1));
    });

    test('PDF, imagem grande e câmera sem permissão não chegam à API', () async {
      final repository = _FakeRepository();
      expect(erroDe(await useCase(repository, _FakeSeletor(_pdf)).adicionar(7)), 'imagemInvalida');
      expect(
        erroDe(await useCase(repository, _FakeSeletor(_jpeg, tamanho: 10 * 1024 * 1024 + 1)).adicionar(7)),
        'arquivoMuitoGrande',
      );
      final semPermissao = _FakeSeletor(_jpeg, erroCamera: HandledException(message: 'cameraSemPermissao'));
      expect(erroDe(await useCase(repository, semPermissao).adicionar(7, camera: true)), 'cameraSemPermissao');
      expect(repository.enviadas, isEmpty);
    });
  });

  group('ComunidadeImagensSecao', () {
    late int alteracoes;

    Future<void> montar(WidgetTester tester, _FakeRepository repository, {bool sempre = false, Uint8List? foto}) async {
      alteracoes = 0;
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
          home: Scaffold(
            body: SingleChildScrollView(
              child: ComunidadeImagensSecao(
                comuId: 7,
                sempre: sempre,
                onAlterada: () => alteracoes++,
                criar: (comuId) => ComunidadeImagemViewmodel(
                  comunidadeImagemUseCase: useCase(repository, _FakeSeletor(foto ?? _jpeg)),
                  comuId: comuId,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    /// A seção mostra o progresso enquanto o texto é digitado: sem pumpAndSettle.
    Future<void> avanca(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('visitante: vê as imagens sem ações; sem imagens ou com erro, a seção some', (tester) async {
      await montar(tester, _FakeRepository(gerencia: false, imagens: [_outra]));
      expect(find.byKey(const ValueKey('comunidadeImagem2')), findsOneWidget);
      expect(find.byKey(const Key('comunidadeAdicionarImagem')), findsNothing);
      expect(find.byKey(const ValueKey('comunidadeImagemMenu2')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await montar(tester, _FakeRepository(gerencia: false));
      expect(find.byKey(const Key('comunidadeImagens')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await montar(tester, _FakeRepository()..erro = Exception('x'));
      expect(find.byKey(const Key('comunidadeImagens')), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await montar(tester, _FakeRepository()..erro = Exception('x'), sempre: true);
      expect(find.text('comunidadeImagensErro'), findsOneWidget);
    });

    testWidgets('liderança adiciona com texto pela galeria e pela câmera', (tester) async {
      final repository = _FakeRepository();
      await montar(tester, repository);
      expect(find.text('comunidadeImagensNenhuma'), findsOneWidget);

      await tester.tap(find.byKey(const Key('comunidadeAdicionarImagem')));
      await avanca(tester);
      await tester.enterText(find.byKey(const Key('eventoImagemTexto')), 'Nossa festa');
      await tester.tap(find.text('enviar'));
      await tester.pumpAndSettle();
      expect(find.text('Nossa festa'), findsOneWidget);
      expect(find.text('comunidadeImagens (1)'), findsOneWidget, reason: 'plano sem limite de imagens');

      await tester.tap(find.byKey(const Key('comunidadeTirarFoto')));
      await avanca(tester);
      await tester.tap(find.text('enviar'));
      await tester.pumpAndSettle();
      expect(repository.enviadas, [(7, 'image/jpeg', 'Nossa festa'), (7, 'image/jpeg', null)]);
      expect(alteracoes, 2);

      await tester.tap(find.byKey(const Key('comunidadeTirarFoto')));
      await avanca(tester);
      await tester.tap(find.text('cancelar'));
      await tester.pumpAndSettle();
      expect(repository.enviadas, hasLength(2));
      expect(alteracoes, 2, reason: 'desistir não altera nada');
    });

    testWidgets('liderança troca a capa, edita o texto e exclui com confirmação', (tester) async {
      final repository = _FakeRepository(
        imagens: [
          const ComunidadeImagemModel(cimaId: 1, comuId: 7, texto: 'A'),
          _outra,
        ],
      );
      await montar(tester, repository);

      Future<void> acao(int id, String item) async {
        await tester.tap(find.byKey(ValueKey('comunidadeImagemMenu$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
      }

      await acao(2, 'eventoDefinirCapa');
      expect(repository.capas, [(2, true)]);

      await acao(1, 'eventoEditarTexto');
      await tester.enterText(find.byKey(const Key('eventoImagemTexto')), '');
      await tester.tap(find.text('salvar'));
      await tester.pumpAndSettle();
      expect(repository.textos, [(1, '')]);

      await acao(2, 'comunidadeExcluirImagem');
      expect(repository.excluidas, isEmpty);
      await tester.tap(find.text('EXCLUIR'));
      await tester.pumpAndSettle();
      expect(repository.excluidas, [2]);
      expect(find.byKey(const ValueKey('comunidadeImagem2')), findsNothing);
      expect(alteracoes, 3);
    });

    testWidgets('erro no envio aparece na seção; no limite do plano, adicionar abre o aviso do plano', (tester) async {
      await montar(tester, _FakeRepository(), foto: _pdf);
      await tester.tap(find.byKey(const Key('comunidadeAdicionarImagem')));
      await tester.pumpAndSettle();
      expect(find.text('imagemInvalida'), findsOneWidget);
      expect(alteracoes, 0);

      await tester.pumpWidget(const SizedBox());
      final cheia = _FakeRepository(
        limite: 3,
        imagens: [for (var i = 1; i <= 3; i++) ComunidadeImagemModel(cimaId: i, comuId: 7)],
      );
      await montar(tester, cheia);
      expect(find.text('comunidadeImagens (3/3)'), findsOneWidget);
      expect(find.text('comunidadeImagensLimitePlano'), findsOneWidget);
      await tester.tap(find.byKey(const Key('comunidadeAdicionarImagem')));
      await tester.pumpAndSettle();
      expect(cheia.enviadas, isEmpty);
      expect(find.text('planoLimiteComunidadeDescricao\n\nplanoRecursoImagensComunidade: 3'), findsOneWidget);
    });

    testWidgets('403 planoLimite da API no envio abre o aviso do plano', (tester) async {
      final repository = _FakeRepository(limite: 10)
        ..erroEnvio = HttpServiceException(
          message: kPlanoLimite,
          code: 403,
          debugMessage: {'recurso': kPlanoRecursoImagensComunidade, 'limite': 10},
        );
      await montar(tester, repository);
      expect(find.text('comunidadeImagens (0/10)'), findsOneWidget);
      await tester.tap(find.byKey(const Key('comunidadeAdicionarImagem')));
      await avanca(tester);
      await tester.tap(find.text('enviar'));
      await tester.pumpAndSettle();
      expect(find.text('planoLimiteComunidadeDescricao\n\nplanoRecursoImagensComunidade: 10'), findsOneWidget);
      expect(find.text('planoLimite'), findsOneWidget);
    });

    testWidgets('tocar abre em tela cheia com o texto', (tester) async {
      await montar(tester, _FakeRepository(gerencia: false, imagens: [_capa]));
      await tester.tap(find.byKey(const ValueKey('comunidadeImagem1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final foto = tester.widget<FotoView>(find.byType(FotoView));
      expect((foto.url, foto.texto, foto.titulo), ('https://s/1.jpg', 'Fachada', null));
    });
  });

  test('descartar com a carga em andamento não avisa ninguém', () async {
    final viewModel = ComunidadeImagemViewmodel(comunidadeImagemUseCase: useCase(_FakeRepository()), comuId: 7);
    final carga = viewModel.carregarCommand.execute();
    viewModel.dispose();
    await carga;
  });

  testWidgets('o card da comunidade mostra a capa só quando há uma', (tester) async {
    Future<void> card(String? capaUrl) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ComunidadeCard(
            comunidade: ComunidadeLocalModel(comuId: 1, comuNome: 'Matriz', capaUrl: capaUrl),
            onTap: () {},
          ),
        ),
      ),
    );
    await card(null);
    expect(find.byType(Image), findsNothing);
    await card('https://s/capa.jpg');
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('Matriz'), findsOneWidget);
  });
}
