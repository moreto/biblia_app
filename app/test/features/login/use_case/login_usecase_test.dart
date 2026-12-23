import 'package:app/data/model/configuracao/configuracao_app_model.dart';
import 'package:app/data/model/login_model.dart';
import 'package:app/data/model/usuario/usuario_dispositivo_model.dart';
import 'package:app/features/access/configuracao_app/repository/configuracao_app_repository.dart';
import 'package:app/features/access/configuracao_app/use_case/configuracao_app_usecase.dart';
import 'package:app/features/access/login/repository/login_repository.dart';
import 'package:app/features/access/login/use_case/login_usecase.dart';
import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

const _chave = '5oAaa+hIOTQzGUxHYn8o6mHfQqEi9PXb4kBGpCQ+fn0=';

class _FakeConfiguracaoAppRepository implements ConfiguracaoAppRepository {
  @override
  Future<Result<List<ConfiguracaoAppModel>>> listar() async =>
      const Result.ok([ConfiguracaoAppModel(citeChave: kConfCryptKeyB64, citeValor: _chave)]);
}

class _FakeLoginRepository implements LoginRepository {
  _FakeLoginRepository(this.resposta);

  final Result<LoginModel> resposta;
  String? senhaRecebida;
  int chamadas = 0;

  @override
  Future<Result<LoginModel>> login({required String email, required String senha}) async {
    chamadas++;
    senhaRecebida = senha;
    return resposta;
  }

  @override
  Future<Result<void>> otpSend({required String email}) async {
    chamadas++;
    return const Result.ok(null);
  }

  @override
  Future<Result<LoginModel>> otpVerify({required String email, required String otp}) async {
    chamadas++;
    return resposta;
  }

  ({String email, String key, String novaSenha})? trocaRecebida;
  Result<void> respostaTroca = const Result.ok(null);

  @override
  Future<Result<void>> esqueciSenha({required String email}) async {
    chamadas++;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> esqueciSenhaConfirmar({
    required String email,
    required String key,
    required String novaSenha,
  }) async {
    chamadas++;
    trocaRecebida = (email: email, key: key, novaSenha: novaSenha);
    return respostaTroca;
  }

  Result<String> respostaFundo = const Result.ok('https://api.test/api/v1/fundo/imagem/lg01.webp');

  @override
  Future<Result<String>> fundoAleatorio() async => respostaFundo;

  final dispositivos = <UsuarioDispositivoModel>[];
  Result<UsuarioDispositivoModel>? respostaDispositivo;

  @override
  Future<Result<UsuarioDispositivoModel>> registrarDispositivo(UsuarioDispositivoModel dispositivo) async {
    dispositivos.add(dispositivo);
    return respostaDispositivo ?? Result.ok(dispositivo);
  }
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

const _aparelho = UsuarioDispositivoModel(
  udisDeviceId: 'abc123',
  udisNome: ' Pixel 8 ',
  udisSistemaOperacional: 'Android 15',
);

LoginUseCase _useCase(
  _FakeLoginRepository repo, {
  DispositivoAtual? dispositivo,
  _FakeStorage? storage,
  String? fuso = 'America/Sao_Paulo',
}) => LoginUseCase(
  loginRepository: repo,
  configuracaoAppUseCase: ConfiguracaoAppUseCase(configuracaoAppRepository: _FakeConfiguracaoAppRepository()),
  dispositivo: dispositivo ?? () async => _aparelho,
  lerFuso: () async => fuso,
  storage: storage ?? _FakeStorage(),
);

String? _mensagem(Result<Object?> result) => switch (result) {
  Error(error: HandledException(message: final m)) => m,
  _ => null,
};

void main() {
  setUp(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
  });
  tearDown(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
  });

  group('validações', () {
    final useCase = _useCase(_FakeLoginRepository(Result.ok(LoginModel(usuaId: 1, token: 'tk'))));

    test('e-mail', () {
      expect(useCase.validateEmail(''), 'emailObrigatorio');
      expect(useCase.validateEmail('a@b'), 'emailInvalido');
      expect(useCase.validateEmail(' a@b.com '), isNull);
    });

    test('senha e código', () {
      expect(useCase.validateSenha(''), 'informeSenha');
      expect(useCase.validateCodigo('12345'), 'informeCodigo6Digitos');
      expect(useCase.validateCodigo('12a456'), 'informeCodigo6Digitos');
      expect(useCase.validateCodigo('123456'), isNull);
    });

    test('mensagem de erro', () {
      expect(useCase.errorMessage(HandledException(message: 'x')), 'x');
      expect(useCase.errorMessage(HttpServiceException(message: 'erroApi')), 'erroApi');
      expect(useCase.errorMessage(Exception()), kDefaultAppError);
    });
  });

  test('login válido criptografa a senha e grava a sessão', () async {
    final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));

    final result = await _useCase(repo).login(email: ' a@b.com ', senha: 'segredo');

    expect(result, isA<Ok<LoginModel>>());
    expect(repo.senhaRecebida, isNot('segredo'));
    expect(await Encrypt().decryptString(repo.senhaRecebida!, _chave), 'segredo');
    expect(AuthSession.instance.isLogged, isTrue);
    expect(AuthSession.instance.userId, 7);
  });

  test('login inválido não chama a API', () async {
    final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));

    final result = await _useCase(repo).login(email: 'a@b.com', senha: '');

    expect(_mensagem(result), 'informeSenha');
    expect(repo.chamadas, 0);
  });

  test('token vazio da API vira tokenInvalido e não grava a sessão', () async {
    final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: '')));

    final result = await _useCase(repo).otpVerify(email: 'a@b.com', otp: '123456');

    expect(_mensagem(result), 'tokenInvalido');
    expect(AuthSession.instance.isLogged, isFalse);
  });

  test('erro da API é repassado sem gravar a sessão', () async {
    final repo = _FakeLoginRepository(Result.error(HttpServiceException(message: 'usuarioSenhaInvalidos', code: 401)));

    final result = await _useCase(repo).login(email: 'a@b.com', senha: 'x');

    expect(result, isA<Error<LoginModel>>());
    expect(AuthSession.instance.isLogged, isFalse);
  });

  group('imagem de fundo', () {
    test('devolve a URL sorteada pela API', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      expect(await _useCase(repo).fundo(), 'https://api.test/api/v1/fundo/imagem/lg01.webp');
    });

    test('sem imagens ou com erro da API devolve null (a tela fica com o fundo padrão)', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')))
        ..respostaFundo = Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404));
      expect(await _useCase(repo).fundo(), isNull);
    });
  });

  group('lembrar e-mail', () {
    final logado = Result<LoginModel>.ok(LoginModel(usuaId: 7, token: 'tk'));

    test('login com o check marcado grava o e-mail aparado', () async {
      final storage = _FakeStorage();
      final useCase = _useCase(_FakeLoginRepository(logado), storage: storage);

      await useCase.login(email: ' a@b.com ', senha: 'segredo', lembrarEmail: true);
      await pumpEventQueue();

      expect(storage.dados[kSavedLoginEmail], 'a@b.com');
      expect(await useCase.emailSalvo(), 'a@b.com');
    });

    test('login por código com o check desmarcado apaga o e-mail salvo', () async {
      final storage = _FakeStorage()..dados[kSavedLoginEmail] = 'a@b.com';
      final useCase = _useCase(_FakeLoginRepository(logado), storage: storage);

      await useCase.otpVerify(email: 'a@b.com', otp: '123456', lembrarEmail: false);
      await pumpEventQueue();

      expect(await useCase.emailSalvo(), isNull);
    });

    test('login com erro ou sem informar o check não mexe no e-mail salvo', () async {
      final storage = _FakeStorage()..dados[kSavedLoginEmail] = 'a@b.com';
      final erro = _FakeLoginRepository(Result.error(HttpServiceException(message: 'usuarioSenhaInvalidos')));

      await _useCase(erro, storage: storage).login(email: 'c@d.com', senha: 'x', lembrarEmail: true);
      await _useCase(_FakeLoginRepository(logado), storage: storage).login(email: 'c@d.com', senha: 'x');
      await pumpEventQueue();

      expect(storage.dados[kSavedLoginEmail], 'a@b.com');
    });

    test('e-mail salvo vazio vale como não salvo', () async {
      final storage = _FakeStorage()..dados[kSavedLoginEmail] = '  ';
      expect(await _useCase(_FakeLoginRepository(logado), storage: storage).emailSalvo(), isNull);
    });
  });

  group('esqueci a senha', () {
    final logado = Result<LoginModel>.ok(LoginModel(usuaId: 7, token: 'tk'));

    test('validações da nova senha e da confirmação', () {
      final useCase = _useCase(_FakeLoginRepository(logado));
      expect(useCase.validateNovaSenha(''), 'informeNovaSenha');
      expect(useCase.validateNovaSenha('12345'), 'senhaMinimo6');
      expect(useCase.validateNovaSenha('123456'), isNull);
      expect(useCase.validateConfirmacao('123456', ''), 'informeConfirmacaoSenha');
      expect(useCase.validateConfirmacao('123456', '1234567'), 'senhasDiferentes');
      expect(useCase.validateConfirmacao('123456', '123456'), isNull);
    });

    test('pedido do código exige e-mail válido', () async {
      final repo = _FakeLoginRepository(logado);
      expect(_mensagem(await _useCase(repo).esqueciSenha(email: 'x')), 'emailInvalido');
      expect(repo.chamadas, 0);
      expect(await _useCase(repo).esqueciSenha(email: ' a@b.com '), isA<Ok<void>>());
      expect(repo.chamadas, 1);
    });

    test('confirmação criptografa a nova senha, apara e-mail e código e não loga', () async {
      final repo = _FakeLoginRepository(logado);

      final result = await _useCase(repo)
          .esqueciSenhaConfirmar(email: ' a@b.com ', codigo: ' 123456 ', novaSenha: 'segredo', confirmacao: 'segredo');

      expect(result, isA<Ok<void>>());
      final enviado = repo.trocaRecebida!;
      expect((enviado.email, enviado.key), ('a@b.com', '123456'));
      expect(await Encrypt().decryptString(enviado.novaSenha, _chave), 'segredo');
      expect(AuthSession.instance.isLogged, isFalse);
    });

    test('dados inválidos não chamam a API', () async {
      final repo = _FakeLoginRepository(logado);
      final useCase = _useCase(repo);

      expect(
        _mensagem(
          await useCase.esqueciSenhaConfirmar(
            email: 'a@b.com',
            codigo: '12',
            novaSenha: 'segredo',
            confirmacao: 'segredo',
          ),
        ),
        'informeCodigo6Digitos',
      );
      expect(
        _mensagem(
          await useCase.esqueciSenhaConfirmar(
            email: 'a@b.com',
            codigo: '123456',
            novaSenha: 'segredo',
            confirmacao: 'outra',
          ),
        ),
        'senhasDiferentes',
      );
      expect(repo.chamadas, 0);
    });

    test('código diferente do enviado: erro da API é repassado', () async {
      final repo = _FakeLoginRepository(logado)
        ..respostaTroca = Result.error(HttpServiceException(message: 'codigoTrocaSenhaInvalido', code: 400));
      final useCase = _useCase(repo);

      final result = await useCase.esqueciSenhaConfirmar(
        email: 'a@b.com',
        codigo: '654321',
        novaSenha: 'segredo',
        confirmacao: 'segredo',
      );

      expect(result, isA<Error<void>>());
      expect(useCase.errorMessage((result as Error<void>).error), 'codigoTrocaSenhaInvalido');
    });
  });

  group('registro do dispositivo', () {
    test('login por senha com sucesso registra o aparelho (textos aparados)', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));

      await _useCase(repo).login(email: 'a@b.com', senha: 'segredo');
      await pumpEventQueue();

      final enviado = repo.dispositivos.single;
      expect(
        (enviado.udisDeviceId, enviado.udisNome, enviado.udisSistemaOperacional),
        ('abc123', 'Pixel 8', 'Android 15'),
      );
    });

    test('login por código com sucesso também registra', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));

      await _useCase(repo).otpVerify(email: 'a@b.com', otp: '123456');
      await pumpEventQueue();

      expect(repo.dispositivos, hasLength(1));
    });

    test('login com erro ou token inválido não registra', () async {
      final erro = _FakeLoginRepository(Result.error(HttpServiceException(message: 'usuarioSenhaInvalidos')));
      await _useCase(erro).login(email: 'a@b.com', senha: 'x');
      final semToken = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: '')));
      await _useCase(semToken).otpVerify(email: 'a@b.com', otp: '123456');
      await pumpEventQueue();

      expect(erro.dispositivos, isEmpty);
      expect(semToken.dispositivos, isEmpty);
    });

    test('aparelho sem informações (web/desktop) não chama a API e não afeta o login', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      final useCase = _useCase(repo, dispositivo: () async => throw UnsupportedError('desktop'));

      final result = await useCase.login(email: 'a@b.com', senha: 'segredo');
      await pumpEventQueue();

      expect(result, isA<Ok<LoginModel>>());
      expect(repo.dispositivos, isEmpty);
      expect(_mensagem(await useCase.registrarDispositivo()), 'dispositivoIndisponivel');
    });

    test('erro da API no registro não afeta o login', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')))
        ..respostaDispositivo = Result.error(HttpServiceException(message: 'erroGeralApi', code: 500));

      final result = await _useCase(repo).login(email: 'a@b.com', senha: 'segredo');
      await pumpEventQueue();

      expect(result, isA<Ok<LoginModel>>());
      expect(AuthSession.instance.isLogged, isTrue);
      expect(repo.dispositivos, hasLength(1));
    });

    test('corta nos tamanhos das colunas e exige os três campos', () async {
      AuthSession.instance.setLoggedUser(token: 'tk', userId: 7);
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      final longo = _useCase(
        repo,
        dispositivo: () async =>
            UsuarioDispositivoModel(udisDeviceId: 'i' * 100, udisNome: 'n' * 100, udisSistemaOperacional: 's' * 70),
      );

      expect(await longo.registrarDispositivo(), isA<Ok<void>>());
      final enviado = repo.dispositivos.single;
      expect(
        (enviado.udisDeviceId.length, enviado.udisNome.length, enviado.udisSistemaOperacional.length),
        (90, 90, 60),
      );

      final semNome = _useCase(
        repo,
        dispositivo: () async =>
            const UsuarioDispositivoModel(udisDeviceId: 'x', udisNome: ' ', udisSistemaOperacional: 'iOS'),
      );
      expect(_mensagem(await semNome.registrarDispositivo()), 'dispositivoIndisponivel');
      expect(repo.dispositivos, hasLength(1));
    });

    test('sem sessão não registra', () async {
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      expect(_mensagem(await _useCase(repo).registrarDispositivo()), 'tokenInvalido');
      expect(repo.dispositivos, isEmpty);
    });

    test('UsuarioDispositivoModel lê a resposta da API e envia só os campos do corpo', () {
      final model = UsuarioDispositivoModel.fromJson({
        'udisId': '3',
        'usua_id': 7,
        'udisDeviceId': 'abc',
        'udisNome': 'Pixel',
        'udisSistemaOperacional': 'Android 15',
        'udis_plataforma': 'android',
        'udisVersaoApp': '1.2.0',
        'udis_app_instalado_em': '2026-01-02T06:04:05.000Z',
        'udisFuso': 'America/Sao_Paulo',
      });
      expect((model.udisId, model.usuaId, model.udloIp), (3, 7, null));
      expect((model.udisPlataforma, model.udisVersaoApp, model.udisFuso), ('android', '1.2.0', 'America/Sao_Paulo'));
      expect(model.udisAppInstaladoEm, DateTime.utc(2026, 1, 2, 6, 4, 5));
      expect(model.toJson().keys, [
        'udisDeviceId',
        'udisNome',
        'udisSistemaOperacional',
        'udisPlataforma',
        'udisVersaoApp',
        'udisBuildApp',
        'udisLoja',
        'udisAppInstaladoEm',
        'udisAppAtualizadoEm',
        'udisFuso',
        'udloIp',
      ]);
    });

    test('envia plataforma, app instalado e fuso; datas em UTC e opcionais vazios não vão', () async {
      AuthSession.instance.setLoggedUser(token: 'tk', userId: 7);
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      final useCase = _useCase(
        repo,
        dispositivo: () async => UsuarioDispositivoModel(
          udisDeviceId: 'abc',
          udisNome: 'Pixel',
          udisSistemaOperacional: 'Android 15',
          udisPlataforma: 'android',
          udisVersaoApp: ' 1.2.0 ',
          udisBuildApp: '1' * 30,
          udisLoja: '  ',
          udisAppInstaladoEm: DateTime.utc(2026, 1, 2, 6, 4, 5),
          udisAppAtualizadoEm: DateTime.utc(2026, 2, 3, 10),
        ),
      );

      expect(await useCase.registrarDispositivo(), isA<Ok<void>>());
      final json = repo.dispositivos.single.toJson();
      expect(json['udisPlataforma'], 'android');
      expect(json['udisVersaoApp'], '1.2.0');
      expect((json['udisBuildApp'] as String).length, LoginUseCase.kBuildAppMax);
      expect(json['udisLoja'], isNull);
      expect(json['udisAppInstaladoEm'], '2026-01-02T06:04:05.000Z');
      expect(json['udisAppAtualizadoEm'], '2026-02-03T10:00:00.000Z');
      expect(json['udisFuso'], 'America/Sao_Paulo');
    });

    test('sem fuso informado pelo aparelho, o fuso não vai', () async {
      AuthSession.instance.setLoggedUser(token: 'tk', userId: 7);
      final repo = _FakeLoginRepository(Result.ok(LoginModel(usuaId: 7, token: 'tk')));
      expect(await _useCase(repo, fuso: null).registrarDispositivo(), isA<Ok<void>>());
      expect(repo.dispositivos.single.udisFuso, isNull);
    });
  });
}
