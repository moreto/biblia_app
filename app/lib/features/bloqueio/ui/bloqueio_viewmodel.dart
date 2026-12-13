import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

import '../../../config/command.dart';
import '../use_case/bloqueio_usecase.dart';

/// A tela de desbloqueio: pede a biometria e, como saída, sai da conta (depois de confirmar na própria tela).
class BloqueioViewmodel extends ChangeNotifier {
  BloqueioViewmodel({required this.bloqueioUseCase, required Future<void> Function() sair}) {
    desbloquearCommand = Command1<void, String>(bloqueioUseCase.desbloquear);
    sairCommand = Command0<void>(() async {
      await sair();
      _confirmandoSaida = false;
      return const Result.ok(null);
    });
  }

  final BloqueioUseCase bloqueioUseCase;

  late final Command1<void, String> desbloquearCommand;
  late final Command0<void> sairCommand;

  bool _confirmandoSaida = false;

  /// A tela mostra a pergunta "Sair da conta?" no lugar do botão de sair.
  bool get confirmandoSaida => _confirmandoSaida;

  /// Chave de tradução do erro do último desbloqueio, ou null.
  String? get erro => switch (desbloquearCommand.result) {
    Error(error: HandledException(message: final message)) => message,
    Error() => kDefaultAppError,
    _ => null,
  };

  void pedirSaida() {
    _confirmandoSaida = true;
    notifyListeners();
  }

  void cancelarSaida() {
    _confirmandoSaida = false;
    notifyListeners();
  }

  @override
  void dispose() {
    desbloquearCommand.dispose();
    sairCommand.dispose();
    super.dispose();
  }
}

/// A opção de Meus dados > Configurações: se o aparelho tem biometria e se ela está ativa.
class BiometriaViewmodel extends ChangeNotifier {
  BiometriaViewmodel({required this.bloqueioUseCase}) {
    alternarCommand = Command1<void, (bool, String)>((pedido) async {
      final (ativar, motivo) = pedido;
      final resultado = ativar ? await bloqueioUseCase.ativar(motivo) : await bloqueioUseCase.desativar(motivo);
      if (!_descartado) notifyListeners();
      return resultado;
    });
    carregar();
  }

  final BloqueioUseCase bloqueioUseCase;

  late final Command1<void, (bool, String)> alternarCommand;

  bool _disponivel = false;
  bool _carregada = false;
  bool _descartado = false;

  /// O aparelho tem biometria ou senha de tela.
  bool get disponivel => _disponivel;

  /// Já perguntou ao aparelho.
  bool get carregada => _carregada;

  bool get ativo => bloqueioUseCase.ativo;

  /// Chave de tradução do erro do último [alternarCommand] (cancelar não é erro), ou null.
  String? get erro => switch (alternarCommand.result) {
    Error(error: HandledException(message: 'biometriaCancelada')) => null,
    Error(error: HandledException(message: final message)) => message,
    Error() => kDefaultAppError,
    _ => null,
  };

  Future<void> carregar() async {
    _disponivel = await bloqueioUseCase.disponivel();
    _carregada = true;
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    alternarCommand.dispose();
    super.dispose();
  }
}
