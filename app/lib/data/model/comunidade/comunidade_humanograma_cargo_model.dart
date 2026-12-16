import '../biblia/json_reader.dart';

/// Cargo do humanograma (`GET /v1/comunidade-humanograma-cargo`): catálogo único para todas as comunidades
/// (ex.: Padre, Pastor), só de leitura no app. Ordem: [chcaSeq] (nulo por último) e depois [chcaCargo].
class ComunidadeHumanogramaCargoModel {
  const ComunidadeHumanogramaCargoModel({required this.chcaId, required this.chcaCargo, this.chcaSeq});

  final int chcaId;
  final String chcaCargo;

  /// Ordem do cargo nas listas (`chca_seq`); nula vai depois dos que têm.
  final int? chcaSeq;

  factory ComunidadeHumanogramaCargoModel.fromJson(Map<String, dynamic> json) => ComunidadeHumanogramaCargoModel(
    chcaId: JsonReader.inteiro(json, 'chcaId', 'chca_id'),
    chcaCargo: JsonReader.texto(json, 'chcaCargo', 'chca_cargo'),
    chcaSeq: JsonReader.inteiroOpcional(json, 'chcaSeq', 'chca_seq'),
  );
}
