import 'package:commons/commons.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';

/// Fila de moderação (`/v1/moderacao`). Só o perfil Administrador: para os demais a API responde 403 `acessoNegado`.
abstract class ModeracaoFilaRepository {
  /// Itens na situação [status] (`GET /v1/moderacao?status=`), na ordem da API (pendentes: mais denunciados e mais
  /// antigos primeiro; decididos: mais recentes primeiro), até [limite].
  Future<Result<List<ModeracaoItemModel>>> fila(ModeracaoStatus status, {int limite = 100});

  /// Decide um item pendente (`PUT /v1/moderacao`); 404 `registroNaoEncontrado` se já tiver sido decidido.
  Future<Result<void>> decidir(ModeracaoDecisaoBodyModel body);
}
