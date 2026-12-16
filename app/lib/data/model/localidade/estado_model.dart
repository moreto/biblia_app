import '../biblia/json_reader.dart';

/// Estado de um país (`GET /v1/estado?paisId=`, `public.estado`).
class EstadoModel {
  const EstadoModel({required this.estaId, required this.estaNome, required this.estaSigla, this.paisId});

  final int estaId;
  final String estaNome;
  final String estaSigla;

  /// País do estado (nulo se a API não devolver).
  final int? paisId;

  factory EstadoModel.fromJson(Map<String, dynamic> json) => EstadoModel(
    estaId: JsonReader.inteiro(json, 'estaId', 'esta_id'),
    estaNome: JsonReader.texto(json, 'estaNome', 'esta_nome'),
    estaSigla: JsonReader.texto(json, 'estaSigla', 'esta_sigla'),
    paisId: JsonReader.inteiroOpcional(json, 'paisId', 'pais_id'),
  );
}
