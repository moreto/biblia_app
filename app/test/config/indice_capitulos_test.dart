import 'package:app/config/anotacao_leitura.dart';
import 'package:app/config/marca_texto.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show HighlightColor;
import 'package:flutter_test/flutter_test.dart';

/// Secure storage em memória; [falhaReadAll] imita o `readAll` que não devolve nada (um valor que não decifra).
class _FakeStorage implements BBSecureStorage {
  final dados = <String, String>{};
  bool falhaReadAll = false;
  int leiturasTodas = 0;

  @override
  Future<String?> readSecureData(String key) async => dados[key];

  @override
  Future<void> writeSecureData(SecureStorageModel newItem) async => dados[newItem.key] = newItem.value;

  @override
  Future<void> deleteSecureDataByKey(String key) async => dados.remove(key);

  @override
  Future<List<String>> readAllSecureData() async {
    leiturasTodas++;
    return falhaReadAll ? [] : dados.keys.toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AnotacaoTrecho _nota(String id) => (
  id: id,
  versIdInicio: 1,
  inicio: 0,
  versIdFim: 1,
  fim: 3,
  texto: 'texto $id',
  tags: const [],
  atualizadaEm: DateTime(2026, 12, 1),
);

void main() {
  late _FakeStorage storage;

  setUp(() => storage = _FakeStorage());

  group('AnotacaoArmazenamentoLocal.capitulos', () {
    test('lista pelo índice, sem depender do readAll', () async {
      final local = AnotacaoArmazenamentoLocal(storage: storage);
      await local.salvarCapitulo(1, 43, 3, [_nota('a')]);
      await local.salvarCapitulo(2, 19, 23, [_nota('b')]);
      storage.falhaReadAll = true;

      expect(await local.capitulos(), [
        (versaId: 1, livrId: 43, capiNumero: 3),
        (versaId: 2, livrId: 19, capiNumero: 23),
      ]);
    });

    test('apagar as anotações tira o capítulo do índice', () async {
      final local = AnotacaoArmazenamentoLocal(storage: storage);
      await local.salvarCapitulo(1, 43, 3, [_nota('a')]);
      await local.salvarCapitulo(1, 43, 3, const []);

      expect(await local.capitulos(), isEmpty);
      expect(storage.dados.keys, ['$kReadingNotes:indice']);
    });

    test('sem índice (dados antigos), monta pelo readAll uma vez e grava o índice', () async {
      storage.dados['$kReadingNotes:1:43:3'] = AnotacaoArmazenamentoLocal.codificar([_nota('a')]);
      storage.dados['$kReadingHighlights:1:43:3'] = '[]';
      final local = AnotacaoArmazenamentoLocal(storage: storage);

      expect(await local.capitulos(), [(versaId: 1, livrId: 43, capiNumero: 3)]);
      expect(await local.capitulos(), [(versaId: 1, livrId: 43, capiNumero: 3)]);
      expect(storage.leiturasTodas, 1);
    });

    test('capítulo antigo que o readAll não achou entra no índice ao ser lido', () async {
      storage.dados['$kReadingNotes:1:43:3'] = AnotacaoArmazenamentoLocal.codificar([_nota('a')]);
      storage.falhaReadAll = true;
      final local = AnotacaoArmazenamentoLocal(storage: storage);
      expect(await local.capitulos(), isEmpty);

      await local.doCapitulo(1, 43, 3);
      expect(await local.capitulos(), [(versaId: 1, livrId: 43, capiNumero: 3)]);
    });

    test('gravações seguidas, por instâncias diferentes, não perdem capítulos', () async {
      final a = AnotacaoArmazenamentoLocal(storage: storage);
      final b = AnotacaoArmazenamentoLocal(storage: storage);
      await Future.wait([
        a.salvarCapitulo(1, 1, 1, [_nota('a')]),
        b.salvarCapitulo(1, 1, 2, [_nota('b')]),
        a.salvarCapitulo(1, 1, 3, [_nota('c')]),
      ]);

      expect((await a.capitulos()).length, 3);
    });
  });

  group('MarcaTextoArmazenamentoLocal.capitulos', () {
    test('usa o próprio índice, separado do das anotações', () async {
      final marcas = MarcaTextoArmazenamentoLocal(storage: storage);
      await marcas.salvarCapitulo(1, 43, 3, const [(versId: 1, inicio: 0, fim: 2, cor: HighlightColor.amarelo)]);
      await AnotacaoArmazenamentoLocal(storage: storage).salvarCapitulo(1, 19, 23, [_nota('a')]);
      storage.falhaReadAll = true;

      expect(await marcas.capitulos(), [(versaId: 1, livrId: 43, capiNumero: 3)]);
    });
  });
}
