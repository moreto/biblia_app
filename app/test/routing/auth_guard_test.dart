import 'package:app/routing/auth_guard.dart';
import 'package:app/routing/routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('authRedirect sem login', () {
    test('rotas públicas seguem', () {
      for (final path in kPublicRoutes) {
        expect(authRedirect(path: path, isLogged: false), isNull, reason: path);
      }
    });

    test('/ (sem tela própria) vai para a home', () {
      expect(authRedirect(path: Routes.splash, isLogged: false), Routes.home);
    });

    test('rotas da área logada voltam para a home', () {
      for (final path in [
        Routes.dashboard,
        Routes.loggof,
        Routes.notificacao,
        Routes.log,
        Routes.configuracao,
        Routes.menu,
        Routes.bibliaLeitura,
      ]) {
        expect(authRedirect(path: path, isLogged: false), Routes.home, reason: path);
      }
    });
  });

  group('authRedirect com a apresentação pendente (primeiro acesso)', () {
    test('rotas de entrada vão para a apresentação, com ou sem login', () {
      for (final isLogged in [false, true]) {
        for (final path in [Routes.splash, Routes.home, Routes.dashboard]) {
          expect(
            authRedirect(path: path, isLogged: isLogged, apresentacaoPendente: true),
            Routes.apresentacao,
            reason: '$path logado=$isLogged',
          );
        }
      }
    });

    test('a própria apresentação, login e cadastro seguem', () {
      for (final path in [Routes.apresentacao, Routes.login, Routes.registro]) {
        expect(authRedirect(path: path, isLogged: false, apresentacaoPendente: true), isNull, reason: path);
      }
      expect(authRedirect(path: Routes.apresentacao, isLogged: true, apresentacaoPendente: true), isNull);
    });

    test('vista, a apresentação continua acessível para rever', () {
      expect(authRedirect(path: Routes.apresentacao, isLogged: false), isNull);
      expect(authRedirect(path: Routes.home, isLogged: false), isNull);
    });
  });

  group('authRedirect com login', () {
    test('rotas da área logada seguem', () {
      expect(authRedirect(path: Routes.dashboard, isLogged: true), isNull);
      expect(authRedirect(path: Routes.bibliaLeitura, isLogged: true), isNull);
    });

    test('home e login vão para a dashboard', () {
      expect(authRedirect(path: Routes.home, isLogged: true), Routes.dashboard);
      expect(authRedirect(path: Routes.login, isLogged: true), Routes.dashboard);
      expect(authRedirect(path: Routes.splash, isLogged: true), Routes.dashboard);
    });
  });

  group('authRedirect com a leitura offline disponível (já entrou e baixou uma versão)', () {
    test('sem login, a leitura e as telas dela abrem', () {
      for (final path in kOfflineRoutes) {
        expect(authRedirect(path: path, isLogged: false, leituraOffline: true), isNull, reason: path);
      }
    });

    test('sem login, as demais rotas da área logada continuam voltando para a home', () {
      for (final path in [Routes.dashboard, Routes.comunidade, Routes.mensagemLista, Routes.buscaBiblia]) {
        expect(authRedirect(path: path, isLogged: false, leituraOffline: true), Routes.home, reason: path);
      }
    });

    test('sem a leitura offline, a leitura sem login volta para a home', () {
      expect(authRedirect(path: Routes.bibliaLeitura, isLogged: false), Routes.home);
    });
  });
}
