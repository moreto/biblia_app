import '../biblia/json_reader.dart';

/// Máximo de imagens por comunidade (limite da API).
const kComunidadeImagensMax = 10;

/// Imagem de uma comunidade (`biblia.comunidade_imagem`), guardada no armazenamento.
class ComunidadeImagemModel {
  const ComunidadeImagemModel({required this.cimaId, required this.comuId, this.capa = false, this.texto, this.url});

  final int cimaId;
  final int comuId;

  /// É a imagem de capa (mostrada no card da comunidade).
  final bool capa;

  /// Texto opcional (legenda); nulo sem texto.
  final String? texto;

  /// URL para baixar; nula se o armazenamento não respondeu.
  final String? url;

  factory ComunidadeImagemModel.fromJson(Map<String, dynamic> json) => ComunidadeImagemModel(
    cimaId: JsonReader.inteiro(json, 'cimaId', 'cima_id'),
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    capa: JsonReader.booleanoOpcional(json, 'cimaCapa', 'cima_capa') ?? false,
    texto: switch (JsonReader.textoOpcional(json, 'cimaTexto', 'cima_texto')?.trim()) {
      final texto? when texto.isNotEmpty => texto,
      _ => null,
    },
    url: JsonReader.textoOpcional(json, 'url', 'url'),
  );
}

/// Imagens de uma comunidade, a capa primeiro, e se o usuário pode alterá-las ([gerencia]: criador ou liderança).
class ComunidadeImagensModel {
  const ComunidadeImagensModel({this.gerencia = false, this.imagens = const []});

  final bool gerencia;
  final List<ComunidadeImagemModel> imagens;

  factory ComunidadeImagensModel.fromJson(Map<String, dynamic> json) => ComunidadeImagensModel(
    gerencia: JsonReader.booleanoOpcional(json, 'gerencia', 'gerencia') ?? false,
    imagens: [
      if (json['imagens'] case final List<dynamic> lista)
        for (final item in lista)
          if (item is Map) ComunidadeImagemModel.fromJson(Map<String, dynamic>.from(item)),
    ],
  );
}
