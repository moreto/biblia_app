import 'package:app/data/model/biblia/livro_model.dart';
import 'package:app/data/model/biblia/versao_model.dart';
import 'package:app/features/biblia/biblia_leitura/offline/leitura_offline_repository.dart';
import 'package:app/features/biblia/biblia_leitura/use_case/leitura_offline_usecase.dart';
import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';

import 'offline_fakes.dart';

class _FakeDownload implements LeituraOfflineRepository {
  final baixadas = <int>[];
  final removidas = <int>[];

  @override
  Future<Set<int>> versoesBaixadas() async => baixadas.toSet();

  @override
  Future<Result<void>> baixarVersao(
    int versaId,
    List<int> livrIds, {
    void Function(int prontos, int total)? progresso,
  }) async {
    baixadas.add(versaId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> removerVersao(int versaId) async {
    removidas.add(versaId);
    return const Result.ok(null);
  }
}

void main() {
  late Ambiente amb;
  late _FakeDownload download;
  late bool sessao;
  late int avisos;

  const versao = VersaoModel(versaId: versaId, versaCodigo: 'ARC', versaNome: 'Almeida');
  const livros = [LivroModel(livrId: 43, testId: 2, livrNome: 'João', livrAbrev: 'Jo', livrCapituloCount: 21)];

  LeituraOfflineUseCase criar() => LeituraOfflineUseCase(
    leituraOfflineRepository: download,
    sincronizacao: amb.sincronizacao,
    sessaoAtiva: () => sessao,
    aoMudarVersoes: () async => avisos++,
  );

  setUp(() {
    amb = Ambiente();
    download = _FakeDownload();
    sessao = true;
    avisos = 0;
  });
  tearDown(() => amb.fechar());

  test('com sessão, baixa a versão e avisa a mudança', () async {
    final useCase = criar();
    expect(useCase.semSessao, isFalse);
    expect(await useCase.baixarVersao(versao, livros), isA<Ok<void>>());
    expect(download.baixadas, [versaId]);
    expect(avisos, 1);
  });

  test('sem sessão (leitura offline sem login), não baixa: pede para entrar', () async {
    sessao = false;
    final useCase = criar();
    expect(useCase.semSessao, isTrue);
    final result = await useCase.baixarVersao(versao, livros);
    expect(
      (result as Error).error,
      isA<HandledException>().having((e) => e.message, 'message', 'entreParaBaixarVersao'),
    );
    expect(download.baixadas, isEmpty);
    expect(avisos, 0);
  });

  test('remover a versão avisa a mudança', () async {
    final useCase = criar();
    await useCase.removerVersao(versao);
    expect(download.removidas, [versaId]);
    expect(avisos, 1);
  });
}
