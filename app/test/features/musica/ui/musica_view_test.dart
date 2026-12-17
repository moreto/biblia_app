import 'package:app/config/acesso_offline.dart';
import 'package:app/config/compartilhamento.dart';
import 'package:app/config/versao_preferencia.dart';
import 'package:app/data/model/musica/musica_model.dart';
import 'package:app/features/dashboard/widgets/musica/repository/musica_repository.dart';
import 'package:app/features/dashboard/widgets/musica/ui/musica_view.dart';
import 'package:app/features/dashboard/widgets/musica/ui/musica_viewmodel.dart';
import 'package:app/features/dashboard/widgets/musica/use_case/musica_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

/// Devolve, em ordem, as respostas configuradas (como sorteios sucessivos de `GET /v1/musica/aleatoria`).
class _FakeMusicaRepository implements MusicaRepository {
  _FakeMusicaRepository(this.respostas);

  final List<Result<MusicaModel>> respostas;
  int chamadas = 0;

  @override
  Future<Result<MusicaModel>> aleatoria() async => respostas[chamadas++ % respostas.length];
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

/// Armazenamento em memória do usuário guardado da leitura offline.
class _FakeStorage implements BBSecureStorage {
  final dados = <String, String>{};

  @override
  Future<void> writeSecureData(SecureStorageModel newItem) async => dados[newItem.key] = newItem.value;

  @override
  Future<String?> readSecureData(String key) async => dados[key];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeVersaoPreferencia implements VersaoPreferencia {
  _FakeVersaoPreferencia(this.versaoId);

  @override
  int? versaoId;

  @override
  void setVersaoId(int versaId) => versaoId = versaId;
}

class _FakeCompartilhamento implements Compartilhamento {
  final compartilhados = <({String texto, String? assunto})>[];

  @override
  Future<void> compartilhar(String texto, {String? assunto}) async =>
      compartilhados.add((texto: texto, assunto: assunto));
}

const _noites = MusicaModel(
  musiId: 7,
  musiNome: 'Noites Traiçoeiras',
  musiArtista: 'Padre Marcelo Rossi',
  mgenNome: 'Música Católica',
  musiInspiracao: '  Inspirada no Salmo 23.  ',
  musiSpotify: 'https://open.spotify.com/search/noites',
  musiDeezer: 'https://www.deezer.com/search/noites',
  musiAppleMusic: 'https://music.apple.com/search?term=noites',
);

const _comReferencias = MusicaModel(
  musiId: 9,
  musiNome: '40',
  musiArtista: 'U2',
  mgenNome: 'Rock',
  referencias: [
    MusicaReferencia(livrId: 19, livrNome: 'Salmos', capiNumero: 40, versiculoInicio: 1, versiculoFim: 3),
    MusicaReferencia(livrId: 19, livrNome: 'Salmos', capiNumero: 6, versiculoInicio: 3, versiculoFim: 3),
  ],
);

const _semLinks = MusicaModel(
  musiId: 8,
  musiNome: 'Sem Links',
  musiArtista: 'Artista',
  mgenNome: 'Gospel',
  musiSpotify: '',
  musiDeezer: 'nao-e-url',
  musiAppleMusic: 'ftp://music.apple.com/x',
);

void main() {
  late List<Uri> abertos;
  late bool abrirOk;

  setUp(() {
    abertos = [];
    abrirOk = true;
  });

  MusicaUseCase useCase(List<Result<MusicaModel>> respostas) => MusicaUseCase(
    musicaRepository: _FakeMusicaRepository(respostas),
    abrirUrl: (url) async {
      abertos.add(url);
      return abrirOk;
    },
  );

  MusicaViewmodel criar(List<Result<MusicaModel>> respostas) => MusicaViewmodel(musicaUseCase: useCase(respostas));

  Future<void> montar(WidgetTester tester, MusicaViewmodel viewModel) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: Scaffold(
          body: SingleChildScrollView(child: MusicaView(viewModel: viewModel)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('MusicaReferencia', () {
    test('lê o JSON da API (camelCase) e monta o texto com a faixa ou um versículo só', () {
      final musica = MusicaModel.fromJson({
        'musiId': 9,
        'musiNome': '40',
        'musiArtista': 'U2',
        'mgenNome': 'Rock',
        'referencias': [
          {
            'livrId': 19,
            'livrNome': 'Salmos',
            'livrAbrev': 'Sl',
            'capiNumero': 40,
            'mrefVersiculoInicio': 1,
            'mrefVersiculoFim': 3,
          },
        ],
      });
      expect(musica.referencias.single.texto, 'Salmos 40:1-3');
      expect(_comReferencias.referencias.last.texto, 'Salmos 6:3');
      expect(MusicaModel.fromJson(_noites.toJson()).referencias, isEmpty);
    });

    test('destino: livro, capítulo e o primeiro versículo da faixa, na versão da leitura', () {
      expect(MusicaUseCase.destino(_comReferencias.referencias.first).toQuery(), {
        'livrId': '19',
        'capiNumero': '40',
        'versNumero': '1',
      });
    });
  });

  group('MusicaUseCase', () {
    test('texto compartilhado: nome - artista e só os links válidos', () {
      expect(
        useCase(const []).textoCompartilhado(_noites),
        'Noites Traiçoeiras - Padre Marcelo Rossi\n'
        'Spotify: https://open.spotify.com/search/noites\n'
        'Deezer: https://www.deezer.com/search/noites\n'
        'Apple Music: https://music.apple.com/search?term=noites',
      );
      expect(useCase(const []).textoCompartilhado(_semLinks, mensagem: '  Ouça  '), 'Ouça\n\nSem Links - Artista');
    });

    test('repassa a música sorteada', () async {
      expect((await useCase([Result.ok(_noites)]).aleatoria() as Ok<MusicaModel>).value.musiId, 7);
    });

    test('404 registroNaoEncontrado vira nenhumaMusicaCadastrada', () async {
      final result = await useCase([Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404))])
          .aleatoria();
      expect(((result as Error).error as HandledException).message, 'nenhumaMusicaCadastrada');
    });

    test('outros erros são repassados sem alteração', () async {
      final erro = HttpServiceException(message: 'erroGeralApi', code: 500);
      expect((await useCase([Result.error(erro)]).aleatoria() as Error).error, same(erro));
    });

    test('links válidos na ordem das plataformas; inválidos são ignorados', () {
      final uc = useCase([Result.ok(_noites)]);
      expect(uc.links(_noites).map((l) => l.plataforma), MusicaPlataforma.values);
      expect(uc.links(_semLinks), isEmpty);
    });

    test('inspiração sem espaços e nula quando vazia', () {
      final uc = useCase([Result.ok(_noites)]);
      expect(uc.inspiracao(_noites), 'Inspirada no Salmo 23.');
      expect(uc.inspiracao(_semLinks), isNull);
    });

    test('falha ao abrir o link vira naoFoiPossivelAbrirLink', () async {
      abrirOk = false;
      final uc = useCase([Result.ok(_noites)]);
      final result = await uc.abrirLink(uc.links(_noites).first);
      expect(((result as Error).error as HandledException).message, 'naoFoiPossivelAbrirLink');
    });
  });

  group('MusicaModel', () {
    test('lê o JSON da API em camelCase, com campos opcionais nulos', () {
      final model = MusicaModel.fromJson({
        'musiId': 1,
        'musiNome': 'Nome',
        'musiArtista': 'Artista',
        'mgenNome': 'Rock',
        'musiInspiracao': null,
        'musiSpotify': null,
        'musiDeezer': null,
        'musiAppleMusic': null,
      });
      expect(model.musiId, 1);
      expect(model.mgenNome, 'Rock');
      expect(model.musiSpotify, isNull);
    });
  });

  group('MusicaViewmodel', () {
    test('carrega uma música ao ser criado e sorteia outra no comando', () async {
      final viewModel = criar([Result.ok(_noites), Result.ok(_semLinks)]);
      await pumpEventQueue();
      expect(viewModel.musica?.musiId, 7);
      expect(viewModel.links, hasLength(3));

      await viewModel.aleatoriaCommand.execute();
      expect(viewModel.musica?.musiId, 8);
      expect(viewModel.links, isEmpty);
      expect(viewModel.inspiracao, isNull);
    });

    test('erro em novo sorteio mantém a música atual', () async {
      final viewModel = criar([Result.ok(_noites), Result.error(HandledException(message: 'erroApi'))]);
      await pumpEventQueue();
      await viewModel.aleatoriaCommand.execute();
      expect(viewModel.aleatoriaCommand.error, isTrue);
      expect(viewModel.musica?.musiId, 7);
    });
  });

  group('MusicaView', () {
    testWidgets('sem compartilhamento não mostra o botão', (tester) async {
      await montar(tester, criar([Result.ok(_semLinks)]));
      expect(find.byTooltip('compartilhar'), findsNothing);
    });

    testWidgets('compartilha a música com a mensagem opcional e o nome como assunto', (tester) async {
      final compartilhamento = _FakeCompartilhamento();
      final viewModel = MusicaViewmodel(
        musicaUseCase: MusicaUseCase(
          musicaRepository: _FakeMusicaRepository([Result.ok(_semLinks)]),
          compartilhamento: compartilhamento,
        ),
      );
      await montar(tester, viewModel);

      await tester.tap(find.byTooltip('compartilhar'));
      await tester.pumpAndSettle();
      expect(find.text('Sem Links - Artista'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('mensagemCompartilhar')), 'Escuta essa');
      await tester.tap(find.widgetWithText(FilledButton, 'compartilhar'));
      await tester.pumpAndSettle();

      expect(compartilhamento.compartilhados, [(texto: 'Escuta essa\n\nSem Links - Artista', assunto: 'Sem Links')]);
    });

    testWidgets('mostra a música, abre o link e sorteia outra', (tester) async {
      await montar(tester, criar([Result.ok(_noites), Result.ok(_semLinks)]));

      expect(find.text('Noites Traiçoeiras'), findsOneWidget);
      expect(find.text('Padre Marcelo Rossi · Música Católica'), findsOneWidget);
      expect(find.text('Inspirada no Salmo 23.'), findsOneWidget);
      expect(find.text('ouvirEm'), findsOneWidget);

      await tester.tap(find.text('Spotify'));
      await tester.pumpAndSettle();
      expect(abertos.single.host, 'open.spotify.com');

      await tester.tap(find.text('outraMusica'));
      await tester.pumpAndSettle();
      expect(find.text('Sem Links'), findsOneWidget);
      expect(find.text('ouvirEm'), findsNothing);
    });

    testWidgets('falha ao abrir o link avisa no SnackBar', (tester) async {
      abrirOk = false;
      await montar(tester, criar([Result.ok(_noites)]));

      await tester.tap(find.text('Deezer'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(SnackBar, 'naoFoiPossivelAbrirLink'), findsOneWidget);
    });

    testWidgets('sem músicas cadastradas mostra a mensagem e tenta novamente', (tester) async {
      await montar(
        tester,
        criar([Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404)), Result.ok(_noites)]),
      );

      expect(find.text('nenhumaMusicaCadastrada'), findsOneWidget);
      await tester.tap(find.text('tentarNovamente'));
      await tester.pumpAndSettle();
      expect(find.text('Noites Traiçoeiras'), findsOneWidget);
    });

    testWidgets('erro em novo sorteio mantém a música e avisa no SnackBar', (tester) async {
      await montar(tester, criar([Result.ok(_noites), Result.error(HandledException(message: 'erroApi'))]));

      await tester.tap(find.text('outraMusica'));
      await tester.pumpAndSettle();
      expect(find.text('Noites Traiçoeiras'), findsOneWidget);
      expect(find.widgetWithText(SnackBar, 'erroApi'), findsOneWidget);
    });
  });

  /// Acesso offline com [versoes] baixadas e, se [usuario], um usuário guardado (leitura sem login liberada).
  Future<AcessoOffline> acessoOffline(Set<int> versoes, {bool usuario = true}) async {
    final storage = _FakeStorage();
    if (usuario) storage.dados[kOfflineAccessUser] = '1';
    final acesso = AcessoOffline(versoesBaixadas: () async => versoes, storage: storage, logado: () => false);
    await acesso.carregar();
    return acesso;
  }

  MusicaUseCase useCaseSemLogin(AcessoOffline? acesso, {int? preferida}) => MusicaUseCase(
    musicaRepository: _FakeMusicaRepository([Result.ok(_comReferencias)]),
    estaLogado: () => false,
    acessoOffline: acesso,
    versaoPreferencia: _FakeVersaoPreferencia(preferida),
  );

  group('MusicaUseCase.destinoLeitura', () {
    final salmo40 = _comReferencias.referencias.first;

    test('logado: a leitura na versão atual (sem versaId)', () async {
      final destino = await useCase(const []).destinoLeitura(salmo40);
      expect(destino?.toQuery(), {'livrId': '19', 'capiNumero': '40', 'versNumero': '1'});
    });

    test('sem login, com versão baixada: a preferida se baixada, senão a primeira baixada', () async {
      final acesso = await acessoOffline({7, 3});
      expect((await useCaseSemLogin(acesso, preferida: 7).destinoLeitura(salmo40))?.versaId, 7);
      expect((await useCaseSemLogin(acesso, preferida: 99).destinoLeitura(salmo40))?.versaId, 3);
      expect((await useCaseSemLogin(acesso).destinoLeitura(salmo40))?.versaId, 3);
    });

    test('sem login e sem leitura offline liberada: nulo (pede o login)', () async {
      expect(await useCaseSemLogin(null).destinoLeitura(salmo40), isNull);
      expect(await useCaseSemLogin(await acessoOffline(const {})).destinoLeitura(salmo40), isNull);
      expect(await useCaseSemLogin(await acessoOffline({1}, usuario: false)).destinoLeitura(salmo40), isNull);
    });
  });

  group('MusicaView: passagens citadas', () {
    Future<void> montarComRotas(WidgetTester tester, MusicaViewmodel viewModel) async {
      final router = GoRouter(
        initialLocation: '/teste',
        routes: [
          GoRoute(
            path: '/teste',
            builder: (_, _) => Scaffold(
              body: SingleChildScrollView(child: MusicaView(viewModel: viewModel)),
            ),
          ),
          GoRoute(
            path: Routes.bibliaLeitura,
            builder: (_, state) => Scaffold(body: Text('leitura ${state.uri.query}')),
          ),
          GoRoute(
            path: Routes.login,
            builder: (_, _) => const Scaffold(body: Text('telaLogin')),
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

    testWidgets('mostra "Ler na Bíblia" com cada passagem; tocar abre a leitura no versículo', (tester) async {
      await montarComRotas(tester, criar([Result.ok(_comReferencias)]));

      expect(find.text('lerNaBiblia'), findsOneWidget);
      expect(find.text('Salmos 6:3'), findsOneWidget);
      await tester.tap(find.text('Salmos 40:1-3'));
      await tester.pumpAndSettle();
      expect(find.text('leitura livrId=19&capiNumero=40&versNumero=1'), findsOneWidget);
    });

    testWidgets('sem login, com versão baixada: abre a leitura nela, sem perguntar', (tester) async {
      final acesso = await tester.runAsync(() => acessoOffline({3}));
      await montarComRotas(tester, MusicaViewmodel(musicaUseCase: useCaseSemLogin(acesso)));
      await tester.tap(find.text('Salmos 40:1-3'));
      await tester.pumpAndSettle();

      expect(find.text('lerNaBibliaLoginMensagem'), findsNothing);
      expect(find.text('leitura versaId=3&livrId=19&capiNumero=40&versNumero=1'), findsOneWidget);
    });

    testWidgets('sem login e sem versão baixada: explica e, ao continuar, abre o login', (tester) async {
      await montarComRotas(tester, MusicaViewmodel(musicaUseCase: useCaseSemLogin(null)));
      await tester.tap(find.text('Salmos 40:1-3'));
      await tester.pumpAndSettle();

      expect(find.text('lerNaBibliaLoginMensagem'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('continuarLogin')));
      await tester.pumpAndSettle();
      expect(find.text('telaLogin'), findsOneWidget);
    });

    testWidgets('sem passagens, não mostra "Ler na Bíblia"', (tester) async {
      await montar(tester, criar([Result.ok(_noites)]));
      expect(find.text('lerNaBiblia'), findsNothing);
    });
  });
}
