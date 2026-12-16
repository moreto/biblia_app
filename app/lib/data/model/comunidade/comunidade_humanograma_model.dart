import '../biblia/json_reader.dart';

/// Pessoa da liderança (humanograma) de uma comunidade: um usuário do app ([usuaId]) com um cargo opcional
/// (`GET /v1/comunidade-humanograma-dto/:comuId`, que traz também o nome do perfil e o do cargo); também é o corpo do
/// POST/PUT de `/v1/comunidade-humanograma`.
class ComunidadeHumanogramaModel {
  const ComunidadeHumanogramaModel({
    this.chumId,
    required this.comuId,
    this.comuParentId,
    required this.usuaId,
    this.udetNome,
    this.udetUsuario,
    this.chcaId,
    this.chcaCargo,
    this.chcaSeq,
  });

  /// Nulo enquanto a pessoa não foi gravada.
  final int? chumId;
  final int comuId;

  /// Superior na estrutura hierárquica: o `chumId` de outra pessoa da liderança da mesma comunidade; nulo no topo.
  final int? comuParentId;

  /// Usuário do app que ocupa o cargo.
  final int usuaId;

  /// Nome completo e nome de usuário do perfil (`usuario_detalhe`; só na consulta).
  final String? udetNome;
  final String? udetUsuario;

  /// Cargo (`biblia.comunidade_humanograma_cargo`); nulo sem cargo.
  final int? chcaId;

  /// Nome do cargo (só na consulta, vindo do DTO).
  final String? chcaCargo;

  /// Ordem do cargo (`chca_seq`; só na consulta, vindo do DTO); nula sem cargo ou sem sequência.
  final int? chcaSeq;

  /// Nome para exibir: o nome completo; sem ele, o nome de usuário; sem os dois, vazio.
  String get nome {
    final completo = udetNome?.trim() ?? '';
    return completo.isNotEmpty ? completo : (udetUsuario?.trim() ?? '');
  }

  factory ComunidadeHumanogramaModel.fromJson(Map<String, dynamic> json) => ComunidadeHumanogramaModel(
    chumId: JsonReader.inteiroOpcional(json, 'chumId', 'chum_id'),
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    comuParentId: JsonReader.inteiroOpcional(json, 'comuParentId', 'comu_parent_id'),
    usuaId: JsonReader.inteiro(json, 'usuaId', 'usua_id'),
    udetNome: JsonReader.textoOpcional(json, 'udetNome', 'udet_nome'),
    udetUsuario: JsonReader.textoOpcional(json, 'udetUsuario', 'udet_usuario'),
    chcaId: JsonReader.inteiroOpcional(json, 'chcaId', 'chca_id'),
    chcaCargo: JsonReader.textoOpcional(json, 'chcaCargo', 'chca_cargo'),
    chcaSeq: JsonReader.inteiroOpcional(json, 'chcaSeq', 'chca_seq'),
  );

  /// Corpo do POST/PUT. Campos nulos são removidos pelo DioProvider; a API grava o cargo ausente como nulo, então
  /// alterar para "sem cargo" limpa o cargo.
  Map<String, dynamic> toJson() => {
    if (chumId != null) 'chumId': chumId,
    'comuId': comuId,
    'comuParentId': comuParentId,
    'usuaId': usuaId,
    'chcaId': chcaId,
  };
}
