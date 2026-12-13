import 'dart:convert';

import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

/// O login que a biometria abre: o usuário, o token e o e-mail (para mostrar na tela). Nunca a senha.
class LoginBiometria {
  const LoginBiometria({required this.usuaId, required this.token, this.email});

  final int usuaId;
  final String token;
  final String? email;

  factory LoginBiometria.fromJson(Map<String, dynamic> json) => LoginBiometria(
    usuaId: (json['usuaId'] as num).toInt(),
    token: json['token'] as String,
    email: json['email'] as String?,
  );

  Map<String, dynamic> toJson() => {'usuaId': usuaId, 'token': token, 'email': ?email};
}

/// Estado da biometria neste aparelho: o login guardado para entrar com ela (no secure storage, só neste aparelho),
/// se o app está bloqueado agora e quando foi para o fundo. Com o login guardado, a biometria está ativa: a tela de
/// login oferece "Entrar com biometria" e, logado, o app pede a biometria ao voltar do fundo. As regras ficam no
/// `BloqueioUseCase`; o `BloqueioPortao` ouve esta classe e cobre o app enquanto [bloqueado].
///
/// Chame [carregar] antes do `runApp`.
class Bloqueio extends ChangeNotifier {
  Bloqueio({BBSecureStorage? storage}) : _storage = storage ?? BBSecureStorage();

  final BBSecureStorage _storage;

  LoginBiometria? _login;
  int? _recusadaPor;
  bool _bloqueado = false;
  DateTime? _saiuEm;

  /// O login que a biometria abre, ou `null` se ela não estiver ativa.
  LoginBiometria? get login => _login;

  /// A biometria está ativa neste aparelho.
  bool get ativo => _login != null;

  /// O usuário que respondeu "Agora não" à oferta.
  int? get recusadaPor => _recusadaPor;

  /// O app está coberto pela tela de desbloqueio.
  bool get bloqueado => _bloqueado;

  /// Quando o app foi para o fundo (desbloqueado), ou `null`.
  DateTime? get saiuEm => _saiuEm;

  /// Lê o login guardado. Gravação ilegível: desativa. O app abre sempre sem sessão, então nunca abre bloqueado.
  Future<void> carregar() async {
    final valor = await _storage.readSecureData(kBloqueioChave);
    _login = null;
    if (valor != null && valor.isNotEmpty) {
      try {
        _login = LoginBiometria.fromJson(Map<String, dynamic>.from(jsonDecode(valor) as Map));
      } catch (error) {
        Log.print(error.toString(), title: 'Bloqueio');
        await _storage.deleteSecureDataByKey(kBloqueioChave);
      }
    }
    _recusadaPor = int.tryParse(await _storage.readSecureData(kBloqueioRecusada) ?? '');
    _bloqueado = false;
    notifyListeners();
  }

  /// Guarda o [login] para a biometria (ativa ou troca o token).
  Future<void> guardar(LoginBiometria login) async {
    _login = login;
    _saiuEm = null;
    notifyListeners();
    await _storage.writeSecureData(SecureStorageModel(kBloqueioChave, jsonEncode(login.toJson())));
    if (_recusadaPor != null) {
      _recusadaPor = null;
      await _storage.deleteSecureDataByKey(kBloqueioRecusada);
    }
  }

  /// Apaga o login guardado e libera o app.
  Future<void> desativar() async {
    _login = null;
    _saiuEm = null;
    _bloqueado = false;
    notifyListeners();
    await _storage.deleteSecureDataByKey(kBloqueioChave);
  }

  Future<void> recusar(int usuaId) async {
    _recusadaPor = usuaId;
    await _storage.writeSecureData(SecureStorageModel(kBloqueioRecusada, '$usuaId'));
  }

  void marcarSaida(DateTime? quando) => _saiuEm = quando;

  void bloquear() {
    if (_bloqueado) return;
    _bloqueado = true;
    _saiuEm = null;
    notifyListeners();
  }

  void liberar() {
    _saiuEm = null;
    if (!_bloqueado) return;
    _bloqueado = false;
    notifyListeners();
  }
}
