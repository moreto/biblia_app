import 'dart:async';

import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/usuario_session.dart';

class LoggofViewmodel extends ChangeNotifier {
  LoggofViewmodel({this.limparDadosLocais, this.esquecerAcessoOffline, this.aoSair});

  /// Apaga do aparelho os dados do usuário que saiu (leitura offline). As marcações ainda não sincronizadas ficam,
  /// para serem enviadas quando ele entrar de novo.
  final Future<void> Function(int usuaId)? limparDadosLocais;

  /// Desliga a leitura offline sem login: quem saiu não deixa a leitura aberta em nome dele no aparelho.
  final Future<void> Function()? esquecerAcessoOffline;

  /// Avisado depois de sair (a biometria continua para entrar de novo, mas o app deixa de ficar coberto).
  final VoidCallback? aoSair;

  void logout() {
    final usuaId = AuthSession.instance.userId;
    final limpar = limparDadosLocais;
    if (usuaId != null && limpar != null) {
      unawaited(limpar(usuaId).catchError((Object e) => Log.print(e.toString(), name: kApp, title: 'Erro')));
    }
    final esquecer = esquecerAcessoOffline;
    if (esquecer != null) {
      unawaited(esquecer().catchError((Object e) => Log.print(e.toString(), name: kApp, title: 'Erro')));
    }
    AuthSession.instance.clear();
    UsuarioSession.instance.clear();
    aoSair?.call();
    notifyListeners();
  }
}
