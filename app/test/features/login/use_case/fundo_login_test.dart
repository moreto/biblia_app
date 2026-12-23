import 'package:app/features/access/login/repository/login_repository.dart';
import 'package:app/features/access/login/use_case/fundo_login.dart';
import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

const _url = 'https://api.test/api/v1/fundo/imagem/lg01.webp';

class _FakeLoginRepository implements LoginRepository {
  final respostas = <Result<String>>[];
  int sorteios = 0;

  @override
  Future<Result<String>> fundoAleatorio() async {
    sorteios++;
    return respostas.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('sorteia e baixa uma vez; as chamadas seguintes usam a mesma imagem', () async {
    final repo = _FakeLoginRepository()..respostas.add(const Result.ok(_url));
    final baixadas = <String>[];
    final fundo = FundoLogin(loginRepository: repo, baixar: (url) async => baixadas.add(url));

    expect(fundo.url, isNull);
    expect(await fundo.preparar(), _url);
    expect(await fundo.preparar(), _url);
    expect(fundo.url, _url);
    expect(repo.sorteios, 1);
    expect(baixadas, [_url]);
  });

  test('download com erro não perde a imagem sorteada (o login baixa ao mostrar)', () async {
    final repo = _FakeLoginRepository()..respostas.add(const Result.ok(_url));
    final fundo = FundoLogin(loginRepository: repo, baixar: (_) async => throw Exception('rede'));

    expect(await fundo.preparar(), _url);
    expect(fundo.url, _url);
  });

  test('sorteio com erro devolve null e a próxima chamada tenta de novo', () async {
    final repo = _FakeLoginRepository()
      ..respostas.add(Result.error(HttpServiceException(message: 'registroNaoEncontrado', code: 404)))
      ..respostas.add(const Result.ok(_url));
    final fundo = FundoLogin(loginRepository: repo, baixar: (_) async {});

    expect(await fundo.preparar(), isNull);
    expect(fundo.url, isNull);
    expect(await fundo.preparar(), _url);
    expect(repo.sorteios, 2);
  });
}
