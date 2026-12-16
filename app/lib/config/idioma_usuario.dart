import 'dart:async';
import 'dart:ui' show Locale;

import 'package:commons/commons.dart';

import '../features/usuario/repository/usuario_repository.dart';
import 'idioma_preferencia.dart';

/// Leva o idioma do app para a API, para os e-mails e as mensagens chegarem no idioma do usuário:
/// - [atualizar] grava o idioma em [AppSession.idioma] (vai no header `x-idioma` de toda requisição: e-mails pedidos
///   pela própria pessoa, como o código de acesso) e, com usuário logado, grava na configuração dele
///   (`PUT /v1/usuario-configuracao/idioma`: avisos enviados a ele por outras pessoas, como os de comunidade);
/// - a gravação na API só acontece se o idioma mudou desde a última gravada para o mesmo usuário, ou depois do login
///   ([aposLogin]); falha só vai para o log e é tentada de novo na próxima chamada.
class IdiomaUsuario {
  IdiomaUsuario({required this.usuarioRepository, AuthSession? sessao, AppSession? app})
    : _sessao = sessao ?? AuthSession.instance,
      _app = app ?? AppSession.instance;

  final UsuarioRepository usuarioRepository;
  final AuthSession _sessao;
  final AppSession _app;

  /// Último idioma gravado na API e o usuário dele.
  ({int usuaId, String idioma})? _gravado;

  /// Idioma do app na forma da API (`pt_br`, `en_us` ou `es_es`): o escolhido ou, sem escolha, o do aparelho.
  static String daApi(Locale? escolhido, [List<Locale>? doAparelho]) => switch (idiomaDoApp(escolhido, doAparelho)) {
    'en' => 'en_us',
    'es' => 'es_es',
    _ => 'pt_br',
  };

  /// Atualiza o idioma no header e, com usuário logado, na API (se mudou). Completa quando a gravação termina.
  Future<void> atualizar(Locale? escolhido, [List<Locale>? doAparelho]) async {
    final idioma = daApi(escolhido, doAparelho);
    _app.setIdioma(idioma);
    final usuaId = _sessao.userId;
    if (!_sessao.isLogged || usuaId == null) return;
    if (_gravado == (usuaId: usuaId, idioma: idioma)) return;

    final result = await usuarioRepository.gravarIdioma(idioma);
    switch (result) {
      case Ok():
        _gravado = (usuaId: usuaId, idioma: idioma);
      case Error(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro ao gravar o idioma');
    }
  }

  /// Depois do login: grava o idioma do app na configuração do usuário (sempre, para cobrir a troca de aparelho).
  Future<void> aposLogin(Locale? escolhido) {
    _gravado = null;
    return atualizar(escolhido);
  }
}
