import 'json_reader.dart';

/// Versão da Bíblia (`GET /v1/versao`).
class VersaoModel {
  const VersaoModel({required this.versaId, required this.versaCodigo, required this.versaNome, this.versaIdioma});

  final int versaId;

  /// Sigla da versão, ex.: "ARC".
  final String versaCodigo;
  final String versaNome;

  /// Idioma da versão, código ISO 639-1 (`pt`, `es`, `en`); nulo em respostas e caches anteriores à coluna.
  final String? versaIdioma;

  factory VersaoModel.fromJson(Map<String, dynamic> json) => VersaoModel(
    versaId: JsonReader.inteiro(json, 'versaId', 'versa_id'),
    versaCodigo: JsonReader.texto(json, 'versaCodigo', 'versa_codigo'),
    versaNome: JsonReader.texto(json, 'versaNome', 'versa_nome'),
    versaIdioma: JsonReader.textoOpcional(json, 'versaIdioma', 'versa_idioma'),
  );

  /// Formato da API, usado também no cache local da leitura offline.
  Map<String, dynamic> toJson() => {
    'versaId': versaId,
    'versaCodigo': versaCodigo,
    'versaNome': versaNome,
    if (versaIdioma != null) 'versaIdioma': versaIdioma,
  };
}
