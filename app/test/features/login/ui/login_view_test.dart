import 'package:app/data/model/configuracao/configuracao_app_model.dart';
import 'package:app/data/model/login_model.dart';
import 'package:app/data/model/usuario/usuario_consentimento_model.dart';
import 'package:app/data/model/usuario/usuario_dispositivo_model.dart';
import 'package:app/features/access/configuracao_app/repository/configuracao_app_repository.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/access/login/repository/login_repository.dart';
import 'package:app/features/access/login/ui/login_view.dart';
import 'package:app/features/access/login/ui/login_viewmodel.dart';
import 'package:app/features/access/login/use_case/login_usecase.dart';
import 'package:app/features/lgpd/usuario_consentimento/repository/usuario_consentimento_repository.dart';
import 'package:app/features/lgpd/usuario_consentimento/use_case/usuario_consentimento_usecase.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

class _FakeConfiguracaoAppRepository implements ConfiguracaoAppRepository {
  @override
  Future<Result<List<ConfiguracaoAppModel>>> listar() async => const Result.ok([
    ConfiguracaoAppModel(citeChave: kConfCryptKeyB64, citeValor: '5oAaa+hIOTQzGUxHYn8o6mHfQqEi9PXb4kBGpCQ+fn0='),
  ]);
}

/// Login sempre com sucesso.
class _FakeLoginRepository implements LoginRepository {
  @override
  Future<Result<LoginModel>> login({required String email, required String senha}) async =>
      Result.ok(LoginModel(usuaId: 7, token: 'tk'));

  @override
  Future<Result<UsuarioDispositivoModel>> registrarDispositivo(UsuarioDispositivoModel dispositivo) async =>
      Result.ok(dispositivo);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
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

/// Termos de uso aceitos ou não, conforme [aceito]; [erro] faz a consulta falhar.
class _FakeUsuarioConsentimentoRepository implements UsuarioConsentimentoRepository {
  _FakeUsuarioConsentimentoRepository({this.aceito = true, this.erro = false});

  final bool aceito;
  final bool erro;
  int consultas = 0;

  @override
  Future<Result<UsuarioConsentimentoListaModel>> listar() async {
    consultas++;
    if (erro) return Result.error(HttpServiceException(message: 'erroGeralApi', code: 500));
    return Result.ok(
      UsuarioConsentimentoListaModel(
        termos: [UsuarioConsentimentoTermoModel(finalidade: 'termosUso', versao: '1', aceito: aceito)],
        historico: const [],
      ),
    );
  }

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
  setUp(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
  });
  tearDown(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
  });

  LoginViewmodel criar(_FakeUsuarioConsentimentoRepository consentimentos) => LoginViewmodel(
    loginUseCase: LoginUseCase(
      loginRepository: _FakeLoginRepository(),
      configuracaoAppUseCase: ConfiguracaoAppUseCase(configuracaoAppRepository: _FakeConfiguracaoAppRepository()),
      dispositivo: () async =>
          const UsuarioDispositivoModel(udisDeviceId: 'abc', udisNome: 'Pixel', udisSistemaOperacional: 'Android'),
      lerFuso: () async => 'America/Sao_Paulo',
      storage: _FakeStorage(),
    ),
    usuarioConsentimentoUseCase: UsuarioConsentimentoUseCase(usuarioConsentimentoRepository: consentimentos),
  );

  /// Monta o login num GoRouter com a dashboard e a tela de aceite (marcadores), entra e devolve o router.
  Future<GoRouter> entrar(WidgetTester tester, LoginViewmodel vm) async {
    final router = GoRouter(
      initialLocation: Routes.login,
      routes: [
        GoRoute(
          path: Routes.login,
          builder: (context, state) => LoginView(viewModel: vm),
        ),
        GoRoute(
          path: Routes.dashboard,
          builder: (context, state) => const Scaffold(body: Text('dashboard')),
        ),
        GoRoute(
          path: Routes.usuarioConsentimento,
          builder: (context, state) => Scaffold(
            body: TextButton(onPressed: () => context.pop(), child: const Text('aceite')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: const [_TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => vm.loginCommand.execute((email: 'a@b.com', senha: 'segredo')));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('após o login, com termo sem aceite, abre a tela de aceite sobre a dashboard', (tester) async {
    final consentimentos = _FakeUsuarioConsentimentoRepository(aceito: false);
    await entrar(tester, criar(consentimentos));

    expect(consentimentos.consultas, 1);
    expect(find.text('aceite'), findsOneWidget);

    // "Voltar" da tela de aceite leva à dashboard.
    await tester.tap(find.text('aceite'));
    await tester.pumpAndSettle();
    expect(find.text('dashboard'), findsOneWidget);
  });

  testWidgets('após o login, com os termos aceitos, vai direto à dashboard', (tester) async {
    final consentimentos = _FakeUsuarioConsentimentoRepository();
    final router = await entrar(tester, criar(consentimentos));

    expect(consentimentos.consultas, 1);
    expect(find.text('dashboard'), findsOneWidget);
    expect(find.text('aceite'), findsNothing);
    expect(router.canPop(), isFalse);
  });

  testWidgets('erro ao consultar os termos não prende o login: vai à dashboard', (tester) async {
    await entrar(tester, criar(_FakeUsuarioConsentimentoRepository(erro: true)));

    expect(find.text('dashboard'), findsOneWidget);
    expect(find.text('aceite'), findsNothing);
  });
}
