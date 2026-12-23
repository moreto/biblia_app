import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
    AppSession.instance.setIdioma(null);
  });
  tearDown(() {
    AuthSession.instance.clear();
    AppSession.instance.clear();
  });

  test('minimal não acrescenta headers de acesso', () {
    final header = Header.getHeader(HeaderType.minimal);

    expect(header.containsKey('x-access-token'), isFalse);
    expect(header.containsKey('x-token'), isFalse);
  });

  test('basicInfo usa o access token da AppSession e vai vazio sem ele', () {
    expect(Header.getHeader(HeaderType.basicInfo)['x-access-token'], kVazio);
    expect(Header.getHeader(HeaderType.basicInfo)['x-access-interface'], 'App');

    AppSession.instance.setConfiguracao(cryptKeyB64: 'chave', accessTokenId: 'tokenApi');
    expect(Header.getHeader(HeaderType.basicInfo)['x-access-token'], 'tokenApi');
  });

  test('x-idioma vai em todos os headers de acesso só depois de o app informar o idioma', () {
    expect(Header.getHeader(HeaderType.basicInfo).containsKey('x-idioma'), isFalse);

    AppSession.instance.setIdioma('en_us');
    AuthSession.instance.setLoggedUser(token: 'tk', userId: 5);
    for (final tipo in [HeaderType.basicInfo, HeaderType.loggedUser, HeaderType.loggedArea]) {
      expect(Header.getHeader(tipo)['x-idioma'], 'en_us', reason: tipo.name);
    }

    AppSession.instance.setIdioma(null);
    expect(Header.getHeader(HeaderType.basicInfo).containsKey('x-idioma'), isFalse);
  });

  test('loggedUser e loggedArea sem sessão lançam headerInvalido', () {
    for (final tipo in [HeaderType.loggedUser, HeaderType.loggedArea]) {
      expect(
        () => Header.getHeader(tipo),
        throwsA(isA<StateError>().having((e) => e.message, 'message', 'headerInvalido')),
        reason: tipo.name,
      );
    }
  });

  test('loggedUser leva token e usuário; loggedArea também a empresa', () {
    AuthSession.instance.setLoggedUser(token: 'tk', userId: 5, emprId: 9);

    final user = Header.getHeader(HeaderType.loggedUser);
    expect(user['x-token'], 'tk');
    expect(user['x-user'], '5');
    expect(user.containsKey('x-empresa'), isFalse);

    expect(Header.getHeader(HeaderType.loggedArea)['x-empresa'], '9');
  });

  test('só os endpoints públicos vão sem o token do usuário', () {
    const publicos = {
      ApiCore.configuracaoApp,
      ApiCore.funcionalidade,
      ApiCore.fundoAleatorio,
      ApiCore.fundoImagem,
      ApiCore.healt,
      ApiCore.login,
      ApiCore.esqueciSenha,
      ApiCore.esqueciSenhaConfirmar,
      ApiCore.musicaAleatoriaPublica,
      ApiCore.oracaoAleatoriaPublica,
      ApiCore.versiculoAleatorioPublico,
      ApiCore.otpSend,
      ApiCore.otpVerify,
      ApiCore.registro,
      ApiCore.traducao,
      ApiCore.usuarioAtivacaoConfirmar,
      ApiCore.moderacaoTexto,
    };
    const semToken = {HeaderType.minimal, HeaderType.basicInfo};
    expect({...ApiCore.values.where((a) => semToken.contains(a.headerType))}, publicos);
  });
}
