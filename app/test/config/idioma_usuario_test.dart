import 'dart:ui' show Locale;

import 'package:app/config/idioma_usuario.dart';
import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/usuario/usuario_fakes.dart';

void main() {
  late FakeUsuarioRepository repository;
  late IdiomaUsuario idioma;

  setUp(() {
    AuthSession.instance.clear();
    AppSession.instance.setIdioma(null);
    repository = FakeUsuarioRepository();
    idioma = IdiomaUsuario(usuarioRepository: repository);
  });
  tearDown(() {
    AuthSession.instance.clear();
    AppSession.instance.setIdioma(null);
  });

  test('idioma da API: o escolhido ou o do aparelho; não suportado vira português', () {
    expect(IdiomaUsuario.daApi(const Locale('en', 'US')), 'en_us');
    expect(IdiomaUsuario.daApi(const Locale('es', 'ES')), 'es_es');
    expect(IdiomaUsuario.daApi(const Locale('pt', 'BR')), 'pt_br');
    expect(IdiomaUsuario.daApi(null, const [Locale('es', 'MX')]), 'es_es');
    expect(IdiomaUsuario.daApi(null, const [Locale('fr', 'FR')]), 'pt_br');
  });

  test('sem login só atualiza o header; não chama a API', () async {
    await idioma.atualizar(const Locale('en', 'US'));
    expect(AppSession.instance.idioma, 'en_us');
    expect(repository.idiomas, isEmpty);
  });

  test('logado grava na API só quando o idioma muda; depois do login grava de novo', () async {
    AuthSession.instance.setLoggedUser(token: 'tk', userId: 7);

    await idioma.atualizar(const Locale('es', 'ES'));
    await idioma.atualizar(const Locale('es', 'ES'));
    expect(repository.idiomas, ['es_es']);

    await idioma.atualizar(const Locale('en', 'US'));
    expect(repository.idiomas, ['es_es', 'en_us']);
    expect(AppSession.instance.idioma, 'en_us');

    await idioma.aposLogin(const Locale('en', 'US'));
    expect(repository.idiomas, ['es_es', 'en_us', 'en_us']);
  });

  test('outro usuário logado no mesmo aparelho recebe o idioma', () async {
    AuthSession.instance.setLoggedUser(token: 'tk', userId: 7);
    await idioma.atualizar(const Locale('en', 'US'));
    AuthSession.instance.setLoggedUser(token: 'tk2', userId: 8);
    await idioma.atualizar(const Locale('en', 'US'));
    expect(repository.idiomas, ['en_us', 'en_us']);
  });
}
