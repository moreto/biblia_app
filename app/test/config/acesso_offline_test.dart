import 'package:app/config/acesso_offline.dart';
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

void main() {
  late _FakeStorage storage;
  late Set<int> versoes;
  late bool logado;
  late int? usuarioDaSessao;

  AcessoOffline criar() => AcessoOffline(
    versoesBaixadas: () async => versoes,
    storage: storage,
    logado: () => logado,
    usuarioDaSessao: () => usuarioDaSessao,
  );

  setUp(() {
    storage = _FakeStorage();
    versoes = {};
    logado = false;
    usuarioDaSessao = null;
  });

  test('sem usuário guardado não fica disponível, mesmo com versão baixada', () async {
    versoes = {1};
    final acesso = criar();
    await acesso.carregar();
    expect(acesso.disponivel, isFalse);
    expect(acesso.usuaId, isNull);
  });

  test('usuário guardado sem versão baixada não fica disponível', () async {
    storage.dados[kOfflineAccessUser] = '7';
    final acesso = criar();
    await acesso.carregar();
    expect(acesso.disponivel, isFalse);
    expect(acesso.usuaId, isNull);
  });

  test('usuário guardado e versão baixada: sem login, a leitura usa o usuário guardado', () async {
    storage.dados[kOfflineAccessUser] = '7';
    versoes = {1};
    final acesso = criar();
    await acesso.carregar();
    expect(acesso.disponivel, isTrue);
    expect(acesso.ativo, isTrue);
    expect(acesso.usuaId, 7);
  });

  test('com sessão vale o usuário da sessão e o modo offline não fica ativo', () async {
    storage.dados[kOfflineAccessUser] = '7';
    versoes = {1};
    final acesso = criar();
    await acesso.carregar();
    logado = true;
    usuarioDaSessao = 9;
    expect(acesso.ativo, isFalse);
    expect(acesso.usuaId, 9);
  });

  test('lembrar grava o usuário; baixar uma versão libera; esquecer (logoff) desliga', () async {
    final acesso = criar();
    await acesso.carregar();
    var avisos = 0;
    acesso.addListener(() => avisos++);

    await acesso.lembrar(7);
    expect(storage.dados[kOfflineAccessUser], '7');
    expect(acesso.disponivel, isFalse);

    versoes = {1};
    await acesso.atualizarVersoes();
    expect(acesso.disponivel, isTrue);

    await acesso.esquecer();
    expect(storage.dados.containsKey(kOfflineAccessUser), isFalse);
    expect(acesso.disponivel, isFalse);
    expect(avisos, greaterThanOrEqualTo(3));
  });

  test('remover a última versão desliga a leitura offline', () async {
    storage.dados[kOfflineAccessUser] = '7';
    versoes = {1};
    final acesso = criar();
    await acesso.carregar();
    versoes = {};
    await acesso.atualizarVersoes();
    expect(acesso.disponivel, isFalse);
  });

  test('falha ao ler as versões baixadas conta como nenhuma', () async {
    storage.dados[kOfflineAccessUser] = '7';
    final acesso = AcessoOffline(
      versoesBaixadas: () async => throw Exception('banco'),
      storage: storage,
      logado: () => false,
      usuarioDaSessao: () => null,
    );
    await acesso.carregar();
    expect(acesso.disponivel, isFalse);
  });
}
