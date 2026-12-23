import 'dart:async';

import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../config/device_info.dart';
import '../../../../data/model/login_model.dart';
import '../../../../data/model/usuario/usuario_dispositivo_model.dart';
import '../../../bloqueio/use_case/bloqueio_usecase.dart';
import '../../configuracao_app/use_case/configuracao_app_usecase.dart';
import '../repository/login_repository.dart';
import 'fundo_login.dart';

/// Lê o aparelho atual (id, nome, sistema operacional, plataforma e o app instalado); lança se a plataforma não tiver
/// essas informações.
typedef DispositivoAtual = Future<UsuarioDispositivoModel> Function();

Future<UsuarioDispositivoModel> _dispositivoDoAparelho() async {
  final info = DeviceInfo.instance;
  await info.initialize();
  return UsuarioDispositivoModel(
    udisDeviceId: info.deviceId,
    udisNome: info.name,
    udisSistemaOperacional: info.operatingSystem,
    udisPlataforma: info.platform,
    udisVersaoApp: info.appVersion,
    udisBuildApp: info.appBuild,
    udisLoja: info.appStore,
    udisAppInstaladoEm: info.appInstalledAt,
    udisAppAtualizadoEm: info.appUpdatedAt,
  );
}

/// Regras de negócio do login. As validações devolvem a chave de tradução do erro, ou null se o valor é válido.
///
/// Login com sucesso (senha ou código) grava a sessão e registra o aparelho do usuário
/// (`POST /v1/usuario-dispositivo`, [registrarDispositivo]) em segundo plano: o login não espera nem falha por
/// causa do registro.
///
/// "Lembrar e-mail": depois de um login com sucesso, o e-mail é gravado no aparelho ([kSavedLoginEmail]) se
/// `lembrarEmail` for true e apagado se for false; login com erro não mexe no e-mail salvo. [emailSalvo] o lê ao
/// abrir a tela.
///
/// Leitura offline: depois de um login com sucesso, [aoEntrar] recebe o `usuaId` (guarda o usuário para a leitura
/// sem login e dispara a sincronização do que foi feito offline), sem o login esperar.
///
/// Biometria ([bloqueioUseCase]): com ela ativa no aparelho, [entrarComBiometria] entra na conta guardada sem a
/// senha; depois do login por senha ou código, [biometriaAOferecer] diz se vale oferecer ativá-la.
class LoginUseCase {
  LoginUseCase({
    required this.loginRepository,
    required this.configuracaoAppUseCase,
    DispositivoAtual? dispositivo,
    Future<String?> Function()? lerFuso,
    BBSecureStorage? storage,
    this.aoEntrar,
    this.bloqueioUseCase,
    this.fundoLogin,
  }) : _dispositivo = dispositivo ?? _dispositivoDoAparelho,
       _lerFuso = lerFuso ?? DeviceInfo.fuso,
       _storage = storage ?? BBSecureStorage();

  final BBSecureStorage _storage;

  /// Chamado com o `usuaId` depois de cada login com sucesso; erros só vão para o log.
  final Future<void> Function(int usuaId)? aoEntrar;

  /// Entrar com a biometria (nulo nos testes que não usam).
  final BloqueioUseCase? bloqueioUseCase;

  /// Tamanhos das colunas de `public.usuario_dispositivo` (id, nome, sistema operacional, versão, build, loja e fuso).
  static const kDeviceIdMax = 90;
  static const kNomeDispositivoMax = 90;
  static const kSistemaOperacionalMax = 60;
  static const kPlataformaMax = 10;
  static const kVersaoAppMax = 20;
  static const kBuildAppMax = 20;
  static const kLojaMax = 60;
  static const kFusoMax = 60;

  /// Lê o fuso atual do aparelho (injetável nos testes).
  final Future<String?> Function() _lerFuso;

  /// Tamanho mínimo da nova senha no "esqueci a senha" (o mesmo do cadastro).
  static const senhaMinimo = 6;

  final DispositivoAtual _dispositivo;

  final LoginRepository loginRepository;

  /// Imagem de fundo preparada durante o splash; sem ela, [fundo] sorteia na hora.
  final FundoLogin? fundoLogin;

  /// Fornece a chave de criptografia da senha, lida de `GET /v1/configuracao-app`.
  final ConfiguracaoAppUseCase configuracaoAppUseCase;
  final Encrypt _encrypt = Encrypt();

  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final _codigoRegex = RegExp(r'^\d{6}$');

  // ---------- validações ----------

  String? validateEmail(String? email) {
    final value = email?.trim() ?? kVazio;
    if (value.isEmpty) return 'emailObrigatorio';
    if (!_emailRegex.hasMatch(value)) return 'emailInvalido';
    return null;
  }

  String? validateSenha(String? senha) {
    if (senha == null || senha.isEmpty) return 'informeSenha';
    return null;
  }

  String? validateCodigo(String? codigo) {
    if (!_codigoRegex.hasMatch(codigo?.trim() ?? kVazio)) return 'informeCodigo6Digitos';
    return null;
  }

  /// Nova senha da troca por "esqueci a senha": ao menos [senhaMinimo] caracteres (a mesma regra do cadastro).
  String? validateNovaSenha(String? senha) {
    if (senha == null || senha.isEmpty) return 'informeNovaSenha';
    if (senha.length < senhaMinimo) return 'senhaMinimo6';
    return null;
  }

  String? validateConfirmacao(String? senha, String? confirmacao) {
    if (confirmacao == null || confirmacao.isEmpty) return 'informeConfirmacaoSenha';
    if (confirmacao != senha) return 'senhasDiferentes';
    return null;
  }

  /// Chave de tradução da mensagem de um erro devolvido pelas operações de login.
  String errorMessage(Exception error) => switch (error) {
    HandledException(message: final message) => message,
    HttpServiceException(message: final message?) => message,
    _ => kDefaultAppError,
  };

  // ---------- operações ----------

  /// Valida os dados, criptografa a senha com a chave compartilhada com a API e, se der certo, grava a sessão.
  Future<Result<LoginModel>> login({required String email, required String senha, bool? lembrarEmail}) async {
    final invalid = validateEmail(email) ?? validateSenha(senha);
    if (invalid != null) return Result.error(HandledException(message: invalid));

    final String senhaCriptografada;
    switch (await _criptografar(senha)) {
      case Ok<String>(value: final value):
        senhaCriptografada = value;
      case Error<String>(error: final error):
        return Result.error(error);
    }

    final result = await loginRepository.login(email: email.trim(), senha: senhaCriptografada);
    return _logado(_saveSession(result), email: email, lembrarEmail: lembrarEmail);
  }

  // ---------- biometria ----------

  /// A biometria está ativa neste aparelho: o login mostra "Entrar com biometria".
  bool get comBiometria => bloqueioUseCase?.ativo ?? false;

  /// A conta que a biometria abre.
  String? get emailDaBiometria => bloqueioUseCase?.emailDaBiometria;

  /// Confirma a biometria e entra na conta guardada (grava a sessão como o login por senha), mostrando o [motivo].
  Future<Result<LoginModel>> entrarComBiometria(String motivo) async {
    final bloqueio = bloqueioUseCase;
    if (bloqueio == null) return Result.error(HandledException(message: 'biometriaInativa'));
    final result = await bloqueio.entrar(motivo);
    return _logado(_saveSession(result), email: kVazio);
  }

  /// Logo depois do login por senha ou código com o [email]: vale oferecer a biometria? (também troca o token
  /// guardado, se a biometria já estiver ativa para este usuário).
  Future<bool> biometriaAOferecer(String email) async => await bloqueioUseCase?.aoEntrar(email: email) ?? false;

  /// "Agora não" na oferta da biometria.
  Future<void> recusarBiometria() async => bloqueioUseCase?.recusar();

  /// "Usar biometria" na oferta: confirma com ela e ativa.
  Future<Result<void>> ativarBiometria(String motivo, {String? email}) async {
    final bloqueio = bloqueioUseCase;
    if (bloqueio == null) return Result.error(HandledException(message: 'biometriaInativa'));
    return bloqueio.ativar(motivo, email: email?.trim());
  }

  /// Primeiro passo do "esqueci a senha": pede à API o código de troca, enviado ao e-mail (vale 15 minutos e só o
  /// último pedido vale). A API responde igual se o e-mail não existir.
  Future<Result<void>> esqueciSenha({required String email}) async {
    final invalid = validateEmail(email);
    if (invalid != null) return Result.error(HandledException(message: invalid));

    return loginRepository.esqueciSenha(email: email.trim());
  }

  /// Segundo passo do "esqueci a senha": a API confere o código recebido no e-mail e, se for igual ao enviado,
  /// grava a nova senha (criptografada como no login). Não loga: depois o usuário entra com a nova senha.
  Future<Result<void>> esqueciSenhaConfirmar({
    required String email,
    required String codigo,
    required String novaSenha,
    required String confirmacao,
  }) async {
    final invalid =
        validateEmail(email) ??
        validateCodigo(codigo) ??
        validateNovaSenha(novaSenha) ??
        validateConfirmacao(novaSenha, confirmacao);
    if (invalid != null) return Result.error(HandledException(message: invalid));

    final String senhaCriptografada;
    switch (await _criptografar(novaSenha)) {
      case Ok<String>(value: final value):
        senhaCriptografada = value;
      case Error<String>(error: final error):
        return Result.error(error);
    }

    return loginRepository.esqueciSenhaConfirmar(
      email: email.trim(),
      key: codigo.trim(),
      novaSenha: senhaCriptografada,
    );
  }

  /// Criptografa [senha] com a chave compartilhada com a API (`GET /v1/configuracao-app`).
  Future<Result<String>> _criptografar(String senha) async {
    final String chave;
    switch (await configuracaoAppUseCase.cryptKeyB64()) {
      case Ok<String>(value: final value):
        chave = value;
      case Error<String>(error: final error):
        return Result.error(error);
    }

    try {
      return Result.ok(await _encrypt.encryptString(senha, chave));
    } catch (_) {
      return Result.error(HandledException(message: kDefaultAppError));
    }
  }

  Future<Result<void>> otpSend({required String email}) async {
    final invalid = validateEmail(email);
    if (invalid != null) return Result.error(HandledException(message: invalid));

    return loginRepository.otpSend(email: email.trim());
  }

  Future<Result<LoginModel>> otpVerify({required String email, required String otp, bool? lembrarEmail}) async {
    final invalid = validateEmail(email) ?? validateCodigo(otp);
    if (invalid != null) return Result.error(HandledException(message: invalid));

    final result = await loginRepository.otpVerify(email: email.trim(), otp: otp.trim());
    return _logado(_saveSession(result), email: email, lembrarEmail: lembrarEmail);
  }

  /// Registra o aparelho do usuário logado, com a plataforma, o app instalado (versão, build, loja, instalação e
  /// atualização) e o fuso atual. Sem informações do aparelho (ex.: web/desktop) ou sem sessão, não chama a API.
  /// Textos vão aparados e cortados no tamanho das colunas; opcionais vazios não vão. Erros só vão para o log.
  Future<Result<void>> registrarDispositivo() async {
    if (!AuthSession.instance.isLogged) return Result.error(HandledException(message: 'tokenInvalido'));

    final UsuarioDispositivoModel aparelho;
    try {
      aparelho = await _dispositivo();
    } catch (error) {
      Log.print('Dispositivo não registrado: $error', name: kApp, title: 'Dispositivo');
      return Result.error(HandledException(message: 'dispositivoIndisponivel'));
    }

    final dispositivo = UsuarioDispositivoModel(
      udisDeviceId: _corta(aparelho.udisDeviceId, kDeviceIdMax),
      udisNome: _corta(aparelho.udisNome, kNomeDispositivoMax),
      udisSistemaOperacional: _corta(aparelho.udisSistemaOperacional, kSistemaOperacionalMax),
      udisPlataforma: _cortaOpcional(aparelho.udisPlataforma, kPlataformaMax),
      udisVersaoApp: _cortaOpcional(aparelho.udisVersaoApp, kVersaoAppMax),
      udisBuildApp: _cortaOpcional(aparelho.udisBuildApp, kBuildAppMax),
      udisLoja: _cortaOpcional(aparelho.udisLoja, kLojaMax),
      udisAppInstaladoEm: aparelho.udisAppInstaladoEm,
      udisAppAtualizadoEm: aparelho.udisAppAtualizadoEm,
      udisFuso: _cortaOpcional(aparelho.udisFuso ?? await _lerFuso(), kFusoMax),
      udloIp: aparelho.udloIp,
    );
    if (dispositivo.udisDeviceId.isEmpty ||
        dispositivo.udisNome.isEmpty ||
        dispositivo.udisSistemaOperacional.isEmpty) {
      return Result.error(HandledException(message: 'dispositivoIndisponivel'));
    }

    final result = await loginRepository.registrarDispositivo(dispositivo);
    if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Dispositivo');
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(error: final error) => Result.error(error),
    };
  }

  /// A imagem de fundo já sorteada durante o splash ([fundoLogin]), para o login abrir com ela; null se ainda não há.
  String? get fundoPronto => fundoLogin?.url;

  /// URL da imagem de fundo da tela de login, sorteada pela API (a do splash, se houver); null se não houver imagens
  /// ou a chamada falhar (a tela fica com o fundo padrão).
  Future<String?> fundo() async {
    if (fundoLogin case final fundo?) return fundo.preparar();
    try {
      return switch (await loginRepository.fundoAleatorio()) {
        Ok(value: final url) => url,
        Error() => null,
      };
    } catch (_) {
      return null;
    }
  }

  /// E-mail lembrado no aparelho, ou null se não houver (ou se a leitura falhar).
  Future<String?> emailSalvo() async {
    final email = (await _storage.readSecureData(kSavedLoginEmail))?.trim() ?? kVazio;
    return email.isEmpty ? null : email;
  }

  /// Grava o e-mail (aparado) se [lembrar] for true; senão apaga o e-mail salvo.
  Future<void> lembrarEmail({required String email, required bool lembrar}) {
    final value = email.trim();
    if (!lembrar || value.isEmpty) return _storage.deleteSecureDataByKey(kSavedLoginEmail);
    return _storage.writeSecureData(SecureStorageModel(kSavedLoginEmail, value));
  }

  /// Depois de um login com sucesso, dispara o registro do aparelho sem esperar e grava (ou apaga) o e-mail
  /// lembrado conforme [lembrarEmail]; null não mexe no e-mail salvo.
  Result<LoginModel> _logado(Result<LoginModel> result, {required String email, bool? lembrarEmail}) {
    if (result is! Ok<LoginModel>) return result;
    unawaited(registrarDispositivo());
    final entrou = aoEntrar;
    if (entrou != null) {
      unawaited(
        entrou(result.value.usuaId).catchError((Object e) => Log.print(e.toString(), name: kApp, title: 'Erro')),
      );
    }
    if (lembrarEmail != null) unawaited(this.lembrarEmail(email: email, lembrar: lembrarEmail));
    return result;
  }

  /// Como [_corta], mas vazio (ou nulo) vira nulo e não vai no corpo.
  static String? _cortaOpcional(String? valor, int maximo) {
    final texto = _corta(valor ?? kVazio, maximo);
    return texto.isEmpty ? null : texto;
  }

  static String _corta(String valor, int maximo) {
    final texto = valor.trim();
    return texto.length <= maximo ? texto : texto.substring(0, maximo);
  }

  Result<LoginModel> _saveSession(Result<LoginModel> result) {
    switch (result) {
      case Ok<LoginModel>(value: final value):
        try {
          AuthSession.instance.setLoggedUser(token: value.token, userId: value.usuaId);
        } on ArgumentError catch (error) {
          return Result.error(HandledException(message: error.message?.toString() ?? 'tokenInvalido'));
        }
        return result;
      case Error<LoginModel>():
        return result;
    }
  }
}
