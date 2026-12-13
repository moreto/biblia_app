import 'dart:convert';

import 'package:app/config/biometria.dart';
import 'package:app/config/bloqueio.dart';
import 'package:app/features/bloqueio/use_case/bloqueio_usecase.dart';
import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// Biometria do aparelho em teste: [disponivelNoAparelho] e o [resultado] do próximo pedido.
class _FakeBiometria implements Biometria {
  bool disponivelNoAparelho = true;
  ResultadoBiometria resultado = ResultadoBiometria.ok;
  final List<String> pedidos = [];

  @override
  Future<bool> disponivel() async => disponivelNoAparelho;

  @override
  Future<ResultadoBiometria> autenticar(String motivo) async {
    pedidos.add(motivo);
    return resultado;
  }
}

/// Um JWT (sem assinatura válida) que vence em [exp].
String _jwt(DateTime exp) {
  String parte(Map<String, Object> json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
  return '${parte({'alg': 'HS256'})}.${parte({'usuaId': 7, 'exp': exp.millisecondsSinceEpoch ~/ 1000})}.assinatura';
}

void main() {
  final sessao = AuthSession.instance;
  late DateTime agora;
  late _FakeStorage storage;
  late Bloqueio bloqueio;
  late _FakeBiometria biometria;
  late BloqueioUseCase useCase;
  late String token;

  setUp(() async {
    agora = DateTime(2026, 12, 13, 10);
    token = _jwt(agora.add(const Duration(days: 1)));
    storage = _FakeStorage();
    bloqueio = Bloqueio(storage: storage);
    biometria = _FakeBiometria();
    sessao.setLoggedUser(token: token, userId: 7);
    useCase = BloqueioUseCase(
      bloqueio: bloqueio,
      biometria: biometria,
      email: () => 'ana@email.com',
      sessao: sessao,
      agora: () => agora,
    );
  });

  tearDown(sessao.clear);

  String? chaveDoErro(Result<Object?> r) => r is Error<Object?> ? (r.error as HandledException).message : null;

  test('ativar confirma com a biometria e guarda o login (nunca a senha) só no aparelho', () async {
    expect(chaveDoErro(await useCase.ativar('motivo')), isNull);
    expect(biometria.pedidos, ['motivo']);
    expect(storage.dados[kBloqueioChave], contains('"usuaId":7'));
    expect(storage.dados[kBloqueioChave], contains('ana@email.com'));
    expect(bloqueio.bloqueado, isFalse);

    // reaberto: ativa, mas sem sessão o app nunca abre bloqueado
    final reaberto = Bloqueio(storage: storage);
    await reaberto.carregar();
    expect(reaberto.ativo, isTrue);
    expect(reaberto.bloqueado, isFalse);
    expect(reaberto.login?.email, 'ana@email.com');
  });

  test('sem biometria no aparelho, ou cancelando, não ativa', () async {
    biometria.disponivelNoAparelho = false;
    expect(chaveDoErro(await useCase.ativar('m')), 'biometriaIndisponivel');
    biometria
      ..disponivelNoAparelho = true
      ..resultado = ResultadoBiometria.cancelada;
    expect(chaveDoErro(await useCase.ativar('m')), 'biometriaCancelada');
    expect(bloqueio.ativo, isFalse);
    expect(storage.dados.containsKey(kBloqueioChave), isFalse);
  });

  test('sem sessão, não ativa', () async {
    sessao.clear();
    expect(chaveDoErro(await useCase.ativar('m')), 'tokenInvalido');
  });

  test('desativar também pede a biometria', () async {
    await useCase.ativar('m');
    biometria.resultado = ResultadoBiometria.falhou;
    expect(chaveDoErro(await useCase.desativar('m')), 'biometriaFalhou');
    expect(bloqueio.ativo, isTrue);
    biometria.resultado = ResultadoBiometria.ok;
    expect(chaveDoErro(await useCase.desativar('m')), isNull);
    expect(bloqueio.ativo, isFalse);
    expect(storage.dados.containsKey(kBloqueioChave), isFalse);
  });

  test('bloqueia ao voltar depois de 1 minuto fora; antes disso, não', () async {
    await useCase.ativar('m');
    useCase.aoSair();
    agora = agora.add(const Duration(seconds: 50));
    useCase.aoVoltar();
    expect(bloqueio.bloqueado, isFalse);

    useCase.aoSair();
    agora = agora.add(kBloqueioTolerancia);
    useCase.aoVoltar();
    expect(bloqueio.bloqueado, isTrue);

    biometria.resultado = ResultadoBiometria.bloqueada;
    expect(chaveDoErro(await useCase.desbloquear('m')), 'biometriaBloqueada');
    expect(bloqueio.bloqueado, isTrue);
    biometria.resultado = ResultadoBiometria.ok;
    expect(chaveDoErro(await useCase.desbloquear('m')), isNull);
    expect(bloqueio.bloqueado, isFalse);
  });

  test('desativada ou sem sessão, sair e voltar não bloqueia', () async {
    useCase.aoSair();
    agora = agora.add(const Duration(hours: 1));
    useCase.aoVoltar();
    expect(bloqueio.bloqueado, isFalse);

    await useCase.ativar('m');
    sessao.clear();
    useCase.aoSair();
    agora = agora.add(const Duration(hours: 1));
    useCase.aoVoltar();
    expect(bloqueio.bloqueado, isFalse);
  });

  test('o aparelho perdeu a biometria e a senha de tela: libera e desativa (ninguém fica preso)', () async {
    await useCase.ativar('m');
    bloqueio.bloquear();
    biometria.disponivelNoAparelho = false;
    expect(chaveDoErro(await useCase.desbloquear('m')), isNull);
    expect(bloqueio.bloqueado, isFalse);
    expect(bloqueio.ativo, isFalse);
  });

  test('sair da conta mantém a biometria; entrar com ela devolve o login guardado', () async {
    await useCase.ativar('m');
    bloqueio.bloquear();
    sessao.clear();
    useCase.aoSairDaConta();
    expect(bloqueio.bloqueado, isFalse);
    expect(bloqueio.ativo, isTrue);
    expect(useCase.emailDaBiometria, 'ana@email.com');

    biometria.resultado = ResultadoBiometria.cancelada;
    expect(chaveDoErro(await useCase.entrar('m')), 'biometriaCancelada');

    biometria.resultado = ResultadoBiometria.ok;
    final result = await useCase.entrar('m');
    expect(result, isA<Ok>());
    final login = (result as Ok).value;
    expect(login.usuaId, 7);
    expect(login.token, token);
  });

  test('token vencido: não pede a biometria e pede a senha uma vez; o novo login troca o token', () async {
    await useCase.ativar('m');
    biometria.pedidos.clear();
    agora = agora.add(const Duration(days: 1));
    expect(chaveDoErro(await useCase.entrar('m')), 'biometriaSessaoExpirada');
    expect(biometria.pedidos, isEmpty);
    expect(bloqueio.ativo, isTrue);

    final novo = _jwt(agora.add(const Duration(days: 1)));
    sessao.setLoggedUser(token: novo, userId: 7);
    expect(await useCase.aoEntrar(email: 'ana@email.com'), isFalse);
    expect(bloqueio.login?.token, novo);
    expect(chaveDoErro(await useCase.entrar('m')), isNull);
  });

  test('sem biometria ativa, entrar devolve biometriaInativa', () async {
    expect(chaveDoErro(await useCase.entrar('m')), 'biometriaInativa');
  });

  test('depois do login: oferece; "Agora não" não pergunta de novo; outra conta apaga a da anterior', () async {
    expect(await useCase.aoEntrar(email: 'ana@email.com'), isTrue);
    await useCase.recusar();
    expect(await useCase.aoEntrar(email: 'ana@email.com'), isFalse);

    // ativou em Meus dados; ativar limpa a recusa
    await useCase.ativar('m');
    expect(storage.dados.containsKey(kBloqueioRecusada), isFalse);

    // outra pessoa entra neste aparelho: a biometria da Ana sai, e a oferta é para a nova conta
    sessao.setLoggedUser(token: 'b1', userId: 9);
    expect(await useCase.aoEntrar(email: 'bia@email.com'), isTrue);
    expect(bloqueio.ativo, isFalse);

    biometria.disponivelNoAparelho = false;
    expect(await useCase.aoEntrar(email: 'bia@email.com'), isFalse);
  });

  test('lê a expiração do JWT; token que não é JWT não tem expiração', () {
    expect(BloqueioUseCase.expiracaoDoToken(_jwt(DateTime(2027, 1, 1))), DateTime(2027, 1, 1));
    expect(BloqueioUseCase.expiracaoDoToken('t1'), isNull);
    expect(BloqueioUseCase.expiracaoDoToken('a.b.c'), isNull);
  });
}
