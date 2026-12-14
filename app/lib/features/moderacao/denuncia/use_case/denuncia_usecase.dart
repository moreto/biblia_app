import 'package:commons/commons.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import '../repository/denuncia_repository.dart';

/// Regras da denúncia de conteúdo:
/// - o motivo é obrigatório (`informeMotivoDenuncia`);
/// - o detalhe é opcional, sem espaços nas pontas, até [detalheMax] caracteres (`detalheDenunciaMuitoLongo`); vazio
///   não é enviado;
/// - os erros da API chegam como estão (`denunciaDuplicada`, `denunciaProprioConteudo`, `registroNaoEncontrado`).
class DenunciaUseCase {
  DenunciaUseCase({required this.denunciaRepository});

  final DenunciaRepository denunciaRepository;

  /// Tamanho máximo do detalhe (o mesmo da API, `DENUNCIA_DETALHE_MAX`).
  static const detalheMax = 256;

  Future<Result<int>> denunciar({
    required ModeracaoTipo tipo,
    required int refId,
    required DenunciaMotivo? motivo,
    String? detalhe,
  }) {
    if (motivo == null) return Future.value(Result.error(HandledException(message: 'informeMotivoDenuncia')));
    final texto = detalhe?.trim() ?? '';
    if (texto.runes.length > detalheMax) {
      return Future.value(Result.error(HandledException(message: 'detalheDenunciaMuitoLongo')));
    }

    return denunciaRepository.denunciar(
      DenunciaBodyModel(tipo: tipo, refId: refId, motivo: motivo, detalhe: texto.isEmpty ? null : texto),
    );
  }
}
