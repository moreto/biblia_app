import 'package:commons/commons.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';

/// Denúncia de conteúdo de outro usuário (`POST /v1/denuncia`).
abstract class DenunciaRepository {
  /// Envia a denúncia e devolve o `modeId` do item da fila. Erros da API: 404 `registroNaoEncontrado`, 400
  /// `denunciaProprioConteudo` e 409 `denunciaDuplicada`.
  Future<Result<int>> denunciar(DenunciaBodyModel body);
}
