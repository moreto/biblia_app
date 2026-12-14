import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

import '../../../../config/command.dart';
import '../../../../data/model/moderacao/moderacao_model.dart';
import '../use_case/denuncia_usecase.dart';

/// Conteúdo denunciado: tipo e id na API.
typedef DenunciaAlvo = ({ModeracaoTipo tipo, int refId});

/// Estado da folha de denúncia ([DenunciaSheet]): o conteúdo ([alvo]), o motivo escolhido e o envio
/// ([enviarCommand], com o detalhe digitado). Uma instância serve a todas as denúncias da tela: [abrir] zera o
/// estado para um novo conteúdo.
class DenunciaViewmodel extends ChangeNotifier {
  DenunciaViewmodel({required DenunciaUseCase denunciaUseCase}) : _useCase = denunciaUseCase {
    enviarCommand = Command1<int, String?>(_enviar);
  }

  final DenunciaUseCase _useCase;

  late final Command1<int, String?> enviarCommand;

  DenunciaAlvo? _alvo;
  DenunciaAlvo? get alvo => _alvo;

  DenunciaMotivo? _motivo;
  DenunciaMotivo? get motivo => _motivo;

  /// Motivos oferecidos, na ordem da folha.
  List<DenunciaMotivo> get motivos => DenunciaMotivo.values;

  /// Tamanho máximo do detalhe.
  int get detalheMax => DenunciaUseCase.detalheMax;

  /// Prepara a folha para denunciar [tipo] [refId]: sem motivo e sem resultado anterior.
  void abrir(ModeracaoTipo tipo, int refId) {
    _alvo = (tipo: tipo, refId: refId);
    _motivo = null;
    enviarCommand.clearResult();
    notifyListeners();
  }

  void escolherMotivo(DenunciaMotivo motivo) {
    if (_motivo == motivo) return;
    _motivo = motivo;
    enviarCommand.clearResult();
    notifyListeners();
  }

  Future<Result<int>> _enviar(String? detalhe) async {
    final alvo = _alvo;
    if (alvo == null) return Result.error(HandledException(message: 'registroNaoEncontrado'));
    return _useCase.denunciar(tipo: alvo.tipo, refId: alvo.refId, motivo: _motivo, detalhe: detalhe);
  }

  @override
  void dispose() {
    enviarCommand.dispose();
    super.dispose();
  }
}
