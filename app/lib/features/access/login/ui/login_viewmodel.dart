import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/login_model.dart';
import '../../../lgpd/usuario_consentimento/use_case/usuario_consentimento_usecase.dart';
import '../use_case/login_usecase.dart';

/// Modos da tela: login por senha, login por código (OTP) e troca de senha esquecida.
enum LoginMode { senha, codigo, esqueciSenha }

/// Chama o [LoginUseCase] e notifica a view. As regras ficam no use case.
class LoginViewmodel extends ChangeNotifier {
  LoginViewmodel({required this.loginUseCase, this.usuarioConsentimentoUseCase})
    : _fundoUrl = loginUseCase.fundoPronto {
    for (final command in _commands) {
      command.addListener(notifyListeners);
    }
  }

  final LoginUseCase loginUseCase;

  /// Verifica, depois do login, se há termos da LGPD sem aceite; sem ele a verificação não é feita.
  final UsuarioConsentimentoUseCase? usuarioConsentimentoUseCase;

  late final Command1<LoginModel, ({String email, String senha})> loginCommand = Command1(_login);
  late final Command1<void, String> otpSendCommand = Command1(_otpSend);
  late final Command1<LoginModel, ({String email, String otp})> otpVerifyCommand = Command1(_otpVerify);
  late final Command1<void, String> esqueciSenhaCommand = Command1(_esqueciSenha);
  late final Command1<void, ({String email, String codigo, String novaSenha, String confirmacao})>
  esqueciSenhaConfirmarCommand = Command1(_esqueciSenhaConfirmar);

  /// Entra na conta guardada para a biometria; recebe o motivo mostrado no pedido.
  late final Command1<LoginModel, String> biometriaCommand = Command1(_entrarComBiometria);

  List<Command> get _commands => [
    loginCommand,
    otpSendCommand,
    otpVerifyCommand,
    esqueciSenhaCommand,
    esqueciSenhaConfirmarCommand,
    biometriaCommand,
  ];

  LoginMode _mode = LoginMode.senha;
  LoginMode get mode => _mode;

  /// True depois que o código (OTP ou de troca de senha, conforme o [mode]) foi pedido para o e-mail atual.
  bool _codigoEnviado = false;
  bool get codigoEnviado => _codigoEnviado;

  bool get running => _commands.any((command) => command.running);

  /// Check "Lembrar e-mail": começa marcado quando já há e-mail salvo; vale no próximo login com sucesso.
  bool _lembrarEmail = false;
  bool get lembrarEmail => _lembrarEmail;

  void setLembrarEmail(bool value) {
    if (_lembrarEmail == value) return;
    _lembrarEmail = value;
    notifyListeners();
  }

  /// Lê o e-mail salvo e marca o check se houver. Devolve o e-mail para a view preencher o campo.
  Future<String?> carregarEmailSalvo() async {
    final email = await loginUseCase.emailSalvo();
    if (email != null) setLembrarEmail(true);
    return email;
  }

  // ---------- fundo ----------

  /// Imagem de fundo sorteada pela API (já pronta se foi baixada durante o splash); null até carregar (ou se não
  /// houver), e a tela usa o fundo padrão.
  String? _fundoUrl;
  String? get fundoUrl => _fundoUrl;

  /// Busca a imagem de fundo. Não usa [running]: a tela funciona enquanto ela carrega.
  Future<void> carregarFundo() async {
    if (_fundoUrl != null) return;
    final url = await loginUseCase.fundo();
    if (_descartado || url == null || url == _fundoUrl) return;
    _fundoUrl = url;
    notifyListeners();
  }

  // ---------- biometria ----------

  /// A biometria está ativa neste aparelho: a tela mostra "Entrar com biometria".
  bool get comBiometria => loginUseCase.comBiometria;

  /// A conta que a biometria abre.
  String? get emailDaBiometria => loginUseCase.emailDaBiometria;

  /// Depois do login por senha ou código: vale oferecer a biometria?
  Future<bool> biometriaAOferecer(String email) => loginUseCase.biometriaAOferecer(email);

  /// "Agora não" na oferta.
  Future<void> recusarBiometria() => loginUseCase.recusarBiometria();

  /// "Usar biometria" na oferta: confirma com ela e ativa.
  Future<Result<void>> ativarBiometria(String motivo, {String? email}) =>
      loginUseCase.ativarBiometria(motivo, email: email);

  // ---------- LGPD ----------

  /// Depois do login: há termo (LGPD) sem aceite? Se sim, a view leva o usuário à tela de aceite.
  Future<bool> consentimentoPendente() async => await usuarioConsentimentoUseCase?.temPendentes() ?? false;

  // ---------- validações (chaves de tradução) ----------

  String? validateEmail(String? email) => loginUseCase.validateEmail(email);
  String? validateSenha(String? senha) => loginUseCase.validateSenha(senha);
  String? validateCodigo(String? codigo) => loginUseCase.validateCodigo(codigo);
  String? validateNovaSenha(String? senha) => loginUseCase.validateNovaSenha(senha);
  String? validateConfirmacao(String? senha, String? confirmacao) =>
      loginUseCase.validateConfirmacao(senha, confirmacao);

  /// Chave de tradução do erro do último resultado de [command], ou null se não houve erro.
  String? errorMessage(Command command) => switch (command.result) {
    Error(error: final error) => loginUseCase.errorMessage(error),
    _ => null,
  };

  /// Chave de tradução do erro de um [result], ou null se não houve erro.
  String? mensagemDoErro(Result result) => switch (result) {
    Error(error: final error) => loginUseCase.errorMessage(error),
    _ => null,
  };

  // ---------- estado da tela ----------

  void setMode(LoginMode mode) {
    if (_mode == mode) return;
    _mode = mode;
    _codigoEnviado = false;
    notifyListeners();
  }

  /// Ao trocar o e-mail, o código enviado para o anterior deixa de valer na tela.
  void onEmailChanged() {
    if (!_codigoEnviado) return;
    _codigoEnviado = false;
    notifyListeners();
  }

  // ---------- chamadas ----------

  Future<Result<LoginModel>> _login(({String email, String senha}) args) async {
    final result = await loginUseCase.login(email: args.email, senha: args.senha, lembrarEmail: _lembrarEmail);
    _logError(result);
    return result;
  }

  Future<Result<LoginModel>> _entrarComBiometria(String motivo) async {
    final result = await loginUseCase.entrarComBiometria(motivo);
    _logError(result);
    return result;
  }

  Future<Result<void>> _otpSend(String email) async {
    final result = await loginUseCase.otpSend(email: email);
    if (result is Ok) _codigoEnviado = true;
    _logError(result);
    return result;
  }

  Future<Result<LoginModel>> _otpVerify(({String email, String otp}) args) async {
    final result = await loginUseCase.otpVerify(email: args.email, otp: args.otp, lembrarEmail: _lembrarEmail);
    _logError(result);
    return result;
  }

  Future<Result<void>> _esqueciSenha(String email) async {
    final result = await loginUseCase.esqueciSenha(email: email);
    if (result is Ok) _codigoEnviado = true;
    _logError(result);
    return result;
  }

  Future<Result<void>> _esqueciSenhaConfirmar(
    ({String email, String codigo, String novaSenha, String confirmacao}) args,
  ) async {
    final result = await loginUseCase.esqueciSenhaConfirmar(
      email: args.email,
      codigo: args.codigo,
      novaSenha: args.novaSenha,
      confirmacao: args.confirmacao,
    );
    _logError(result);
    return result;
  }

  void _logError(Result result) {
    if (result case Error(error: final error)) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }
  }

  /// A tela saiu antes de a imagem de fundo chegar.
  bool _descartado = false;

  @override
  void dispose() {
    _descartado = true;
    for (final command in _commands) {
      command.removeListener(notifyListeners);
      command.dispose();
    }
    super.dispose();
  }
}
