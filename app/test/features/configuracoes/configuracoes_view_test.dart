import 'package:app/config/biometria.dart';
import 'package:app/config/bloqueio.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/bloqueio/ui/bloqueio_viewmodel.dart';
import 'package:app/features/bloqueio/use_case/bloqueio_usecase.dart';
import 'package:app/features/configuracoes/ui/configuracoes_view.dart';
import 'package:app/features/configuracoes/ui/configuracoes_viewmodel.dart';
import 'package:app/features/configuracoes/use_case/configuracoes_usecase.dart';
import 'package:app/features/usuario/ui/preferencias_aparelho_viewmodel.dart';
import 'package:app/features/usuario/use_case/preferencias_aparelho_usecase.dart';
import 'package:app/features/usuario/use_case/usuario_usecase.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import '../usuario/usuario_fakes.dart';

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

class _FakeBiometria implements Biometria {
  bool disponivelNoAparelho = true;
  ResultadoBiometria resultado = ResultadoBiometria.ok;

  @override
  Future<bool> disponivel() async => disponivelNoAparelho;

  @override
  Future<ResultadoBiometria> autenticar(String motivo) async => resultado;
}

void main() {
  late FakeUsuarioRepository repository;
  late FakePreferencias preferencias;
  late FakeLembrete lembrete;
  late Bloqueio bloqueio;
  late _FakeBiometria biometria;
  late int apresentacoes;

  setUp(() {
    repository = FakeUsuarioRepository();
    preferencias = FakePreferencias();
    lembrete = FakeLembrete();
    bloqueio = Bloqueio(storage: _FakeStorage());
    biometria = _FakeBiometria();
    apresentacoes = 0;
    AppSession.instance.clear();
    AuthSession.instance.setLoggedUser(token: 't1', userId: 7);
  });

  tearDown(AuthSession.instance.clear);

  Future<void> montar(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [TestLocalizationsDelegate(), DefaultMaterialLocalizations.delegate],
        home: ConfiguracoesView(
          viewModel: ConfiguracoesViewmodel(
            configuracoesUseCase: ConfiguracoesUseCase(
              usuarioUseCase: UsuarioUseCase(
                usuarioRepository: repository,
                configuracaoAppUseCase: ConfiguracaoAppUseCase(
                  configuracaoAppRepository: FakeConfiguracaoAppRepository(),
                ),
              ),
              lerVersao: () async => (versao: '1.0.5', build: '1', instaladoEm: null),
            ),
          ),
          preferencias: PreferenciasAparelhoViewmodel(
            preferenciasAparelhoUseCase: PreferenciasAparelhoUseCase(
              temaPreferencia: preferencias,
              idiomaPreferencia: preferencias,
              lembretePreferencia: preferencias,
              lembreteLeitura: lembrete,
            ),
          ),
          biometria: BiometriaViewmodel(
            bloqueioUseCase: BloqueioUseCase(bloqueio: bloqueio, biometria: biometria),
          ),
          onApresentacao: () => apresentacoes++,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> preencherSenha(WidgetTester tester, String atual, String nova, String confirmacao) async {
    await tester.tap(find.text('alterarSenha'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), atual);
    await tester.enterText(campos.at(1), nova);
    await tester.enterText(campos.at(2), confirmacao);
    await tester.tap(find.widgetWithText(FilledButton, 'alterarSenha'));
    await tester.pumpAndSettle();
  }

  testWidgets('mostra as seções e a versão instalada', (tester) async {
    await montar(tester);

    expect(find.text('configuracoes'), findsOneWidget);
    expect(find.text('conta'), findsOneWidget);
    expect(find.text('seguranca'), findsOneWidget);
    expect(find.text('nesteAparelho'), findsOneWidget);
    expect(find.text('versaoApp 1.0.5 (1)'), findsOneWidget);
  });

  testWidgets('altera a senha: fecha o formulário e avisa', (tester) async {
    await montar(tester);
    await preencherSenha(tester, 'segredo', 'nova123', 'nova123');

    expect(repository.senha, 'nova123');
    expect(find.byType(TextFormField), findsNothing);
    expect(find.text('senhaAlterada'), findsOneWidget);
  });

  testWidgets('confirmação diferente mostra o erro no campo e não chama a API', (tester) async {
    await montar(tester);
    await preencherSenha(tester, 'segredo', 'nova123', 'outra12');

    expect(repository.senhas, isEmpty);
    expect(find.text('senhasDiferentes'), findsOneWidget);
  });

  testWidgets('senha atual errada: o formulário continua aberto com o erro', (tester) async {
    await montar(tester);
    await preencherSenha(tester, 'errada', 'nova123', 'nova123');

    expect(repository.senha, 'segredo');
    expect(find.byKey(const ValueKey('trocarSenhaErro')), findsOneWidget);
    expect(find.text('senhaAtualInvalida'), findsOneWidget);
  });

  testWidgets('liga e desliga a biometria', (tester) async {
    await montar(tester);

    await tester.tap(find.text('biometriaTitulo'));
    await tester.pumpAndSettle();
    expect(bloqueio.ativo, isTrue);
    expect(find.text('biometriaAtivada'), findsOneWidget);

    await tester.tap(find.text('biometriaTitulo'));
    await tester.pumpAndSettle();
    expect(bloqueio.ativo, isFalse);
    expect(find.text('biometriaDesativada'), findsOneWidget);
  });

  testWidgets('biometria cancelada não liga nem avisa erro', (tester) async {
    biometria.resultado = ResultadoBiometria.cancelada;
    await montar(tester);

    await tester.tap(find.text('biometriaTitulo'));
    await tester.pumpAndSettle();
    expect(bloqueio.ativo, isFalse);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('aparelho sem biometria: a opção fica desabilitada', (tester) async {
    biometria.disponivelNoAparelho = false;
    await montar(tester);

    expect(find.text('biometriaIndisponivel'), findsOneWidget);
    final opcao = tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'biometriaTitulo'));
    expect(opcao.onChanged, isNull);
  });

  testWidgets('neste aparelho: troca o tema e liga o lembrete', (tester) async {
    await montar(tester);

    await tester.tap(find.text('creme'));
    await tester.pumpAndSettle();
    expect(preferencias.tema, TemaApp.creme);

    await tester.tap(find.text('lembreteLeitura'));
    await tester.pumpAndSettle();
    expect(lembrete.agendados.single, ((hora: 7, minuto: 0), 'lembreteLeituraTitulo'));
  });

  testWidgets('abre a apresentação', (tester) async {
    await montar(tester);

    await tester.scrollUntilVisible(find.text('verApresentacao'), 200);
    await tester.tap(find.text('verApresentacao'));
    await tester.pumpAndSettle();
    expect(apresentacoes, 1);
  });
}
