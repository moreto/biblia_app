import '../biblia/json_reader.dart';

/// Situação de um pedido para entrar em uma comunidade (`csol_situacao`).
enum SolicitacaoSituacao {
  pendente,
  aprovada,
  recusada;

  /// Situação pelo valor da API; desconhecida é tratada como pendente.
  static SolicitacaoSituacao de(String? valor) =>
      SolicitacaoSituacao.values.firstWhere((s) => s.name == valor, orElse: () => SolicitacaoSituacao.pendente);
}

/// Pedido para entrar em uma comunidade (`biblia.comunidade_solicitacao`), como devolvido por
/// `/v1/comunidade-solicitacao` (POST, PUT, `/minhas` e `/:comuId`).
///
/// [comuNome] vem só em `/minhas`; [udetNome] e [udetUsuario] (quem pediu), só nos pendentes da comunidade.
class ComunidadeSolicitacaoModel {
  const ComunidadeSolicitacaoModel({
    required this.csolId,
    required this.comuId,
    required this.usuaId,
    this.situacao = SolicitacaoSituacao.pendente,
    this.csolMensagem,
    this.comuNome,
    this.udetNome,
    this.udetUsuario,
    this.createdAt,
  });

  final int csolId;
  final int comuId;
  final int usuaId;
  final SolicitacaoSituacao situacao;
  final String? csolMensagem;
  final String? comuNome;
  final String? udetNome;
  final String? udetUsuario;
  final DateTime? createdAt;

  factory ComunidadeSolicitacaoModel.fromJson(Map<String, dynamic> json) => ComunidadeSolicitacaoModel(
    csolId: JsonReader.inteiro(json, 'csolId', 'csol_id'),
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    usuaId: JsonReader.inteiro(json, 'usuaId', 'usua_id'),
    situacao: SolicitacaoSituacao.de(JsonReader.textoOpcional(json, 'csolSituacao', 'csol_situacao')),
    csolMensagem: JsonReader.textoOpcional(json, 'csolMensagem', 'csol_mensagem'),
    comuNome: JsonReader.textoOpcional(json, 'comuNome', 'comu_nome'),
    udetNome: JsonReader.textoOpcional(json, 'udetNome', 'udet_nome'),
    udetUsuario: JsonReader.textoOpcional(json, 'udetUsuario', 'udet_usuario'),
    createdAt: JsonReader.data(json, 'createdAt', 'created_at'),
  );
}
