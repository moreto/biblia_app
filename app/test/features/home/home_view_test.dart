import 'package:app/config/acesso_offline.dart';
import 'package:app/config/app_config.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/data/model/funcionalidade/funcionalidade_model.dart';
import 'package:app/data/model/healt_model.dart';
import 'package:app/data/model/musica/musica_model.dart';
import 'package:app/data/model/oracao/oracao_model.dart';
import 'package:app/data/model/versiculo/versiculo_model.dart';
import 'package:app/features/access/home/repository/home_repository.dart';
import 'package:app/features/access/home/ui/home_view.dart';
import 'package:app/features/access/home/ui/home_viewmodel.dart';
import 'package:app/features/access/home/use_case/home_usecase.dart';
import 'package:app/features/access/home/widgets/funcionalidade/repository/funcionalidade_repository.dart';
import 'package:app/features/access/home/widgets/funcionalidade/ui/funcionalidade_viewmodel.dart';
import 'package:app/features/access/home/widgets/funcionalidade/use_case/funcionalidade_usecase.dart';
import 'package:app/features/dashboard/widgets/musica/repository/musica_repository.dart';
import 'package:app/features/dashboard/widgets/musica/ui/musica_viewmodel.dart';
import 'package:app/features/dashboard/widgets/musica/use_case/musica_usecase.dart';
import 'package:app/features/dashboard/widgets/oracao/repository/oracao_repository.dart';
import 'package:app/features/dashboard/widgets/oracao/ui/oracao_viewmodel.dart';
import 'package:app/features/dashboard/widgets/oracao/use_case/oracao_usecase.dart';
import 'package:app/features/dashboard/widgets/versiculo/repository/versiculo_repository.dart';
import 'package:app/features/dashboard/widgets/versiculo/ui/versiculo_viewmodel.dart';
import 'package:app/features/dashboard/widgets/versiculo/use_case/versiculo_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:app/config/nome_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

/// Os cards da home não são o foco aqui: os sorteios falham e o card mostra o próprio erro.
final _semDados = HandledException(message: 'semDados');

class _FakeHomeRepository implements HomeRepository {
  @override
  Future<Result<HealtModel>> healt() async => Result.error(_semDados);
}

class _FakeOracaoRepository implements OracaoRepository {
  @override
  Future<Result<OracaoModel>> aleatoria() async => Result.error(_semDados);
}

class _FakeVersiculoRepository implements VersiculoRepository {
  @override
  Future<Result<VersiculoModel>> aleatorio({int? versaId}) async => Result.error(_semDados);
}

class _FakeMusicaRepository implements MusicaRepository {
  @override
  Future<Result<MusicaModel>> aleatoria() async => Result.error(_semDados);
}

class _FakeFuncionalidadeRepository implements FuncionalidadeRepository {
  @override
  Future<Result<List<FuncionalidadeModel>>> listar() async => const Result.ok([]);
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
  late AppConfig config;

  setUp(() => config = AppConfig());

  Future<void> montar(WidgetTester tester, {AcessoOffline? acessoOffline}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: Routes.home,
      routes: [
        GoRoute(
          path: Routes.home,
          builder: (_, _) => HomeView(
            viewModel: HomeViewmodel(
              homeUseCase: HomeUseCase(homeRepository: _FakeHomeRepository()),
              acessoOffline: acessoOffline,
            ),
            oracaoViewModel: OracaoViewmodel(oracaoUseCase: OracaoUseCase(oracaoRepository: _FakeOracaoRepository())),
            versiculoViewModel: VersiculoViewmodel(
              versiculoUseCase: VersiculoUseCase(versiculoRepository: _FakeVersiculoRepository()),
            ),
            musicaViewModel: MusicaViewmodel(musicaUseCase: MusicaUseCase(musicaRepository: _FakeMusicaRepository())),
            funcionalidadeViewModel: FuncionalidadeViewmodel(
              funcionalidadeUseCase: FuncionalidadeUseCase(funcionalidadeRepository: _FakeFuncionalidadeRepository()),
            ),
          ),
        ),
        GoRoute(
          path: Routes.login,
          builder: (_, _) => const Scaffold(body: Text('tela login')),
        ),
        GoRoute(
          path: Routes.bibliaLeitura,
          builder: (_, _) => const Scaffold(body: Text('tela leitura')),
        ),
        GoRoute(
          path: Routes.apresentacao,
          builder: (_, _) => const Scaffold(body: Text('tela apresentacao')),
        ),
      ],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppConfig>.value(
        value: config,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mostra os cards e os atalhos de tema, idioma e login', (tester) async {
    await montar(tester);

    expect(find.text(kNomeApp), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('tema'), findsOneWidget);
    expect(find.text('idioma'), findsOneWidget);
    expect(find.text('login'), findsOneWidget);
  });

  testWidgets('o atalho de tema abre a escolha e troca o tema do app', (tester) async {
    await montar(tester);

    await tester.tap(find.text('tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('creme'));
    await tester.pumpAndSettle();

    expect(config.tema, TemaApp.creme);
  });

  testWidgets('o atalho de idioma troca o idioma do app', (tester) async {
    await montar(tester);

    await tester.tap(find.text('idioma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español').last);
    await tester.pumpAndSettle();

    expect(config.locale, const Locale('es', 'ES'));
  });

  testWidgets('o atalho de login abre o login', (tester) async {
    await montar(tester);

    await tester.tap(find.text('login'));
    await tester.pumpAndSettle();
    expect(find.text('tela login'), findsOneWidget);
  });

  testWidgets('"conhecer o app" abre a apresentação', (tester) async {
    await montar(tester);

    await tester.tap(find.byTooltip('conhecerApp'));
    await tester.pumpAndSettle();
    expect(find.text('tela apresentacao'), findsOneWidget);
  });

  group('ler a Bíblia offline', () {
    Future<AcessoOffline> acesso({required Set<int> versoes, int? usuario}) async {
      final storage = _FakeStorage();
      if (usuario != null) storage.dados[kOfflineAccessUser] = '$usuario';
      final acesso = AcessoOffline(
        versoesBaixadas: () async => versoes,
        storage: storage,
        logado: () => false,
        usuarioDaSessao: () => null,
      );
      await acesso.carregar();
      return acesso;
    }

    testWidgets('liberada (já entrou e baixou uma versão), o cartão abre a leitura', (tester) async {
      final acessoOffline = await tester.runAsync(() => acesso(versoes: {1}, usuario: 7));
      await montar(tester, acessoOffline: acessoOffline);

      expect(find.byKey(const ValueKey('leituraOffline')), findsOneWidget);
      expect(find.text('lerBibliaOfflineDescricao'), findsOneWidget);
      await tester.tap(find.text('lerBibliaOffline'));
      await tester.pumpAndSettle();
      expect(find.text('tela leitura'), findsOneWidget);
    });

    testWidgets('ainda não liberada, o cartão aparece, explica como liberar e leva ao login', (tester) async {
      final acessoOffline = await tester.runAsync(() => acesso(versoes: {}));
      await montar(tester, acessoOffline: acessoOffline);

      expect(find.text('lerBibliaOfflineComoLiberar'), findsOneWidget);
      await tester.tap(find.text('lerBibliaOffline'));
      await tester.pumpAndSettle();
      expect(find.text('lerBibliaOfflineComoLiberarMensagem'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('continuarLogin')));
      await tester.pumpAndSettle();
      expect(find.text('tela login'), findsOneWidget);
    });
  });
}

class _FakeStorage implements BBSecureStorage {
  final dados = <String, String>{};

  @override
  Future<void> writeSecureData(SecureStorageModel newItem) async => dados[newItem.key] = newItem.value;

  @override
  Future<String?> readSecureData(String key) async => dados[key];

  @override
  Future<void> deleteSecureDataByKey(String key) async => dados.remove(key);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
