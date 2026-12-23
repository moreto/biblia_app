import 'package:commons/commons.dart';

import '../../../../data/model/login_model.dart';
import '../../../../data/model/usuario/usuario_dispositivo_model.dart';

abstract class LoginRepository {
  /// POST /v1/acesso/login. [senha] já deve chegar criptografada (AES-256-GCM).
  Future<Result<LoginModel>> login({required String email, required String senha});

  /// POST /v1/otp/send. Responde igual mesmo se o e-mail não existir.
  Future<Result<void>> otpSend({required String email});

  /// POST /v1/otp/verify. Valida o código de 6 dígitos e devolve o login.
  Future<Result<LoginModel>> otpVerify({required String email, required String otp});

  /// POST /v1/acesso/esqueci-senha. Envia ao e-mail o código de troca de senha; responde igual mesmo se o e-mail
  /// não existir.
  Future<Result<void>> esqueciSenha({required String email});

  /// POST /v1/acesso/esqueci-senha/confirmar. Confere o código ([key]) e grava a nova senha. [novaSenha] já deve
  /// chegar criptografada (AES-256-GCM). Não devolve token: depois é preciso fazer o login.
  Future<Result<void>> esqueciSenhaConfirmar({required String email, required String key, required String novaSenha});

  /// GET /v1/fundo/aleatorio. A URL (`/v1/fundo/imagem/<arquivo>` da API) de uma imagem de fundo sorteada pela API
  /// para a tela de login; erro 404 se não houver imagens.
  Future<Result<String>> fundoAleatorio();

  /// POST /v1/usuario-dispositivo. Registra o aparelho do usuário logado e o log de acesso.
  Future<Result<UsuarioDispositivoModel>> registrarDispositivo(UsuarioDispositivoModel dispositivo);
}
