import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

/// Leitura da Bíblia sem login (e sem conexão) depois que o usuário entrou e baixou uma versão.
///
/// A sessão ([AuthSession]) só existe em memória: fechado o app, entrar de novo exige conexão. Para a leitura
/// continuar disponível, o aparelho guarda o último usuário que entrou ([kOfflineAccessUser]):
/// - [disponivel]: há usuário guardado e ao menos uma versão baixada;
/// - [ativo]: disponível e sem sessão; a leitura usa o que está no aparelho (texto, progresso, marcações) em nome
///   do usuário guardado, e as alterações ficam pendentes até ele entrar de novo;
/// - [usuaId]: o da sessão, ou o guardado quando [ativo]; nulo sem nenhum dos dois.
///
/// [lembrar] roda a cada login; [atualizarVersoes] depois de baixar ou remover uma versão. O logoff não desliga a
/// leitura offline (ela continua em nome de quem saiu); remover as versões baixadas desliga, e [esquecer] apaga o
/// usuário guardado.
class AcessoOffline extends ChangeNotifier {
  AcessoOffline({
    required this._versoesBaixadas,
    BBSecureStorage? storage,
    bool Function()? logado,
    int? Function()? usuarioDaSessao,
  }) : _storage = storage ?? BBSecureStorage(),
       _logado = logado ?? (() => AuthSession.instance.isLogged),
       _usuarioDaSessao = usuarioDaSessao ?? (() => AuthSession.instance.userId);

  final Future<Set<int>> Function() _versoesBaixadas;
  final BBSecureStorage _storage;
  final bool Function() _logado;
  final int? Function() _usuarioDaSessao;

  int? _usuario;
  bool _temVersao = false;

  /// Há usuário guardado e versão baixada: a leitura abre sem login.
  bool get disponivel => _usuario != null && _temVersao;

  /// Sem sessão, lendo offline em nome do usuário guardado.
  bool get ativo => !_logado() && disponivel;

  /// Último usuário que entrou no aparelho (o dono da leitura offline), com ou sem versão baixada.
  int? get usuarioGuardado => _usuario;

  /// Versões (`versaId`) baixadas no aparelho; as que a leitura abre sem login e sem conexão.
  Future<Set<int>> versoesBaixadas() => _versoesBaixadas();

  /// Usuário dono dos dados da leitura: o da sessão ou, sem ela, o guardado (se [ativo]).
  int? get usuaId => _usuarioDaSessao() ?? (ativo ? _usuario : null);

  /// Lê o usuário guardado e se há versão baixada. Roda no `main`, antes do `runApp`.
  Future<void> carregar() async {
    try {
      _usuario = int.tryParse(await _storage.readSecureData(kOfflineAccessUser) ?? '');
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro acesso offline');
    }
    await atualizarVersoes();
    notifyListeners();
  }

  /// Confere de novo se há versão baixada (depois de baixar ou remover).
  Future<void> atualizarVersoes() async {
    bool tem;
    try {
      tem = (await _versoesBaixadas()).isNotEmpty;
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro acesso offline');
      tem = false;
    }
    if (tem == _temVersao) return;
    _temVersao = tem;
    notifyListeners();
  }

  /// Guarda [usuaId] como dono da leitura offline (a cada login).
  Future<void> lembrar(int usuaId) async {
    _usuario = usuaId;
    notifyListeners();
    try {
      await _storage.writeSecureData(SecureStorageModel(kOfflineAccessUser, '$usuaId'));
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro acesso offline');
    }
  }

  /// Apaga o usuário guardado: a leitura offline sem login deixa de abrir.
  Future<void> esquecer() async {
    _usuario = null;
    notifyListeners();
    try {
      await _storage.deleteSecureDataByKey(kOfflineAccessUser);
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro acesso offline');
    }
  }
}
