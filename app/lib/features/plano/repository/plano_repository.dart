import 'package:commons/commons.dart';

import '../../../data/model/plano/plano_model.dart';

/// Planos e assinaturas (`/v1/plano`, `/v1/plano/vigente`, `/v1/plano/comunidade/:comuId` e
/// `/v1/plano/assinatura`).
abstract class PlanoRepository {
  /// Os planos à venda do [tipo] ([kPlanoTipoUsuario] ou [kPlanoTipoComunidade]): o grátis e os das lojas.
  Future<Result<List<PlanoModel>>> planos(String tipo);

  /// O plano do usuário agora, com o uso de cada recurso.
  Future<Result<PlanoVigenteModel>> vigente();

  /// O plano da comunidade [comuId] agora, com o uso de cada recurso (o id de loja só para quem a criou).
  Future<Result<PlanoVigenteModel>> vigenteComunidade(int comuId);

  /// Envia a compra feita na [loja] para a API conferir e gravar; devolve o plano vigente (do usuário ou, se a
  /// compra foi do plano de uma comunidade, da comunidade).
  Future<Result<PlanoVigenteModel>> registrar({required String loja, required String produto, required String compra});
}
