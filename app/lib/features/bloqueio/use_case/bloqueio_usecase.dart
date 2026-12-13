import 'dart:convert';

import 'package:commons/commons.dart';

import '../../../config/biometria.dart';
import '../../../config/bloqueio.dart';
import '../../../data/model/login_model.dart';

/// Regras da biometria:
/// - ativar e desativar, confirmando com ela;
/// - oferecer depois do login;
/// - entrar na conta pela tela de login;
/// - desbloquear o app;
/// - quando bloquear: o app voltou do fundo, logado, depois de [kBloqueioTolerancia].
///
/// Para entrar com a biometria, guarda o login em uso (o usuário, o token e o e-mail; nunca a senha): sair da conta
/// mantém o login guardado, e a biometria entra de novo sem a senha enquanto o token valer. Token vencido: pede a
/// senha uma vez; o login seguinte do mesmo usuário troca o token guardado ([aoEntrar]).
class BloqueioUseCase {
  BloqueioUseCase({
    required this.bloqueio,
    required this.biometria,
    String? Function()? email,
    AuthSession? sessao,
    DateTime Function()? agora,
  }) : _email = email ?? _semEmail,
       _sessao = sessao ?? AuthSession.instance,
       _agora = agora ?? DateTime.now;

  final Bloqueio bloqueio;
  final Biometria biometria;

  /// O e-mail do usuário logado, se conhecido (guardado junto para mostrar na tela de login).
  final String? Function() _email;
  final AuthSession _sessao;
  final DateTime Function() _agora;

  static String? _semEmail() => null;

  bool get ativo => bloqueio.ativo;

  bool get bloqueado => bloqueio.bloqueado;

  /// O e-mail da conta que a biometria abre (na tela de login), ou `null`.
  String? get emailDaBiometria => bloqueio.login?.email;

  Future<bool> disponivel() => biometria.disponivel();

  /// O login em uso, ou `null` sem usuário.
  LoginBiometria? _loginAtual({String? email}) {
    final token = _sessao.token;
    final usuaId = _sessao.userId;
    if (!_sessao.isLogged || token == null || usuaId == null) return null;
    return LoginBiometria(usuaId: usuaId, token: token, email: email ?? _email() ?? _emailGuardado(usuaId));
  }

  String? _emailGuardado(int usuaId) {
    final guardado = bloqueio.login;
    return guardado?.usuaId == usuaId ? guardado?.email : null;
  }

  /// Passa a usar a biometria (para entrar e ao voltar ao app), depois de confirmar com ela.
  Future<Result<void>> ativar(String motivo, {String? email}) async {
    final login = _loginAtual(email: email);
    if (login == null) return Result.error(HandledException(message: 'tokenInvalido'));
    if (!await biometria.disponivel()) return _erro(ResultadoBiometria.indisponivel);
    final resultado = await biometria.autenticar(motivo);
    if (resultado != ResultadoBiometria.ok) return _erro(resultado);
    await bloqueio.guardar(login);
    return const Result.ok(null);
  }

  /// Deixa de usar a biometria, depois de confirmar com ela. Sem biometria nem senha no aparelho, desativa direto
  /// (ela já não protege nada).
  Future<Result<void>> desativar(String motivo) async {
    final resultado = await biometria.disponivel()
        ? await biometria.autenticar(motivo)
        : ResultadoBiometria.indisponivel;
    if (resultado != ResultadoBiometria.ok && resultado != ResultadoBiometria.indisponivel) return _erro(resultado);
    await bloqueio.desativar();
    return const Result.ok(null);
  }

  /// Logo depois de entrar na conta (senha ou código) com o [email]: diz se vale oferecer a biometria.
  /// - mesma conta já com biometria: só troca o token guardado pelo novo;
  /// - outra conta: apaga o login da anterior;
  /// - não oferece a quem já respondeu "Agora não", nem em aparelho sem biometria.
  Future<bool> aoEntrar({String? email}) async {
    final login = _loginAtual(email: email?.trim());
    if (login == null) return false;
    final guardado = bloqueio.login;
    if (guardado != null && guardado.usuaId == login.usuaId) {
      if (guardado.token != login.token || guardado.email != login.email) await bloqueio.guardar(login);
      return false;
    }
    if (guardado != null) await bloqueio.desativar();
    if (bloqueio.recusadaPor == login.usuaId) return false;
    return biometria.disponivel();
  }

  /// "Agora não" na oferta: não pergunta de novo a este usuário (ativa depois em Meus dados > Configurações).
  Future<void> recusar() async {
    final usuaId = _sessao.userId;
    if (usuaId != null) await bloqueio.recusar(usuaId);
  }

  /// Confirma a biometria e devolve o login guardado, para a tela de login gravar a sessão. Token vencido: a
  /// biometria continua ativa, mas pede a senha uma vez (`biometriaSessaoExpirada`).
  Future<Result<LoginModel>> entrar(String motivo) async {
    final login = bloqueio.login;
    if (login == null) return Result.error(HandledException(message: 'biometriaInativa'));
    if (!await biometria.disponivel()) {
      await bloqueio.desativar();
      return Result.error(HandledException(message: 'biometriaIndisponivel'));
    }
    if (_vencido(login.token)) return Result.error(HandledException(message: 'biometriaSessaoExpirada'));
    final resultado = await biometria.autenticar(motivo);
    if (resultado != ResultadoBiometria.ok) return _erro(resultado);
    bloqueio.liberar();
    return Result.ok(LoginModel(usuaId: login.usuaId, token: login.token));
  }

  /// Libera o app depois da biometria. Se o aparelho deixou de ter biometria e senha de tela, libera e desativa (sem
  /// isso a pessoa ficaria presa; para tirar a senha da tela, já precisou dela).
  Future<Result<void>> desbloquear(String motivo) async {
    if (!bloqueio.bloqueado) return const Result.ok(null);
    final resultado = await biometria.disponivel()
        ? await biometria.autenticar(motivo)
        : ResultadoBiometria.indisponivel;
    switch (resultado) {
      case ResultadoBiometria.ok:
        bloqueio.liberar();
      case ResultadoBiometria.indisponivel:
        await bloqueio.desativar();
      default:
        return _erro(resultado);
    }
    return const Result.ok(null);
  }

  /// Saiu da conta: o login da biometria fica (para entrar de novo com ela), e o app não fica coberto.
  void aoSairDaConta() => bloqueio.liberar();

  /// O app foi para o fundo: guarda quando (só com a biometria ativa, logado e com o app liberado).
  void aoSair() {
    if (!bloqueio.ativo || !_sessao.isLogged || bloqueio.bloqueado || bloqueio.saiuEm != null) return;
    bloqueio.marcarSaida(_agora());
  }

  /// O app voltou: bloqueia se ficou fora por [kBloqueioTolerancia] ou mais.
  void aoVoltar() {
    final saiuEm = bloqueio.saiuEm;
    if (saiuEm == null) return;
    if (_sessao.isLogged && _agora().difference(saiuEm) >= kBloqueioTolerancia) {
      bloqueio.bloquear();
    } else {
      bloqueio.marcarSaida(null);
    }
  }

  /// O token (JWT) já venceu, ou vence no próximo minuto. Sem `exp` legível, deixa a API decidir.
  bool _vencido(String token) {
    final exp = expiracaoDoToken(token);
    return exp != null && !_agora().add(const Duration(minutes: 1)).isBefore(exp);
  }

  /// Quando o token (JWT) vence, lido do campo `exp` (segundos) do payload, ou `null` se não der para ler.
  static DateTime? expiracaoDoToken(String token) {
    final partes = token.split('.');
    if (partes.length != 3) return null;
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(partes[1]))));
      if (payload case {'exp': final num exp}) {
        return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000);
      }
    } catch (_) {}
    return null;
  }

  Result<T> _erro<T>(ResultadoBiometria resultado) => Result.error(
    HandledException(
      message: switch (resultado) {
        ResultadoBiometria.cancelada => 'biometriaCancelada',
        ResultadoBiometria.indisponivel => 'biometriaIndisponivel',
        ResultadoBiometria.bloqueada => 'biometriaBloqueada',
        _ => 'biometriaFalhou',
      },
    ),
  );
}
