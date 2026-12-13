import 'package:commons/commons.dart';
import 'package:local_auth/local_auth.dart';

/// Como terminou um pedido de biometria.
enum ResultadoBiometria {
  /// A pessoa confirmou (digital, rosto ou a senha da tela do aparelho).
  ok,

  /// A pessoa (ou o sistema) cancelou.
  cancelada,

  /// O aparelho não tem biometria nem senha de tela configurada.
  indisponivel,

  /// Muitas tentativas erradas: o sistema travou a biometria por um tempo.
  bloqueada,

  /// Não confirmou por outro motivo.
  falhou,
}

/// A biometria do aparelho. Injetável nos testes.
abstract class Biometria {
  /// O aparelho tem biometria ou senha de tela para confirmar quem é.
  Future<bool> disponivel();

  /// Pede a biometria (ou, como alternativa, a senha da tela do aparelho), mostrando o [motivo].
  Future<ResultadoBiometria> autenticar(String motivo);
}

/// [Biometria] pelo `local_auth`: digital ou rosto, com a senha da tela do aparelho como alternativa.
class BiometriaLocal implements Biometria {
  BiometriaLocal({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> disponivel() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (error) {
      Log.print(error.toString(), title: 'Biometria');
      return false;
    }
  }

  @override
  Future<ResultadoBiometria> autenticar(String motivo) async {
    try {
      // o pedido continua se o app for para o fundo no meio (ex.: a tela da senha do aparelho no Android)
      final ok = await _auth.authenticate(localizedReason: motivo, persistAcrossBackgrounding: true);
      return ok ? ResultadoBiometria.ok : ResultadoBiometria.falhou;
    } on LocalAuthException catch (error) {
      Log.print(error.toString(), title: 'Biometria');
      return switch (error.code) {
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled ||
        LocalAuthExceptionCode.timeout ||
        LocalAuthExceptionCode.userRequestedFallback ||
        LocalAuthExceptionCode.authInProgress => ResultadoBiometria.cancelada,
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware => ResultadoBiometria.indisponivel,
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout => ResultadoBiometria.bloqueada,
        _ => ResultadoBiometria.falhou,
      };
    } catch (error) {
      Log.print(error.toString(), title: 'Biometria');
      return ResultadoBiometria.falhou;
    }
  }
}
