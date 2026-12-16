import '../biblia/json_reader.dart';

/// Cargo do humanograma (`GET /v1/comunidade-humanograma-cargo`): catálogo único para todas as comunidades
/// (ex.: Padre, Pastor), só de leitura no app.
class ComunidadeHumanogramaCargoModel {
  const ComunidadeHumanogramaCargoModel({required this.chcaId, required this.chcaCargo});

  final int chcaId;
  final String chcaCargo;

  factory ComunidadeHumanogramaCargoModel.fromJson(Map<String, dynamic> json) => ComunidadeHumanogramaCargoModel(
    chcaId: JsonReader.inteiro(json, 'chcaId', 'chca_id'),
    chcaCargo: JsonReader.texto(json, 'chcaCargo', 'chca_cargo'),
  );
}
