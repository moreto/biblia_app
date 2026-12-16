import '../biblia/json_reader.dart';

/// País (`GET /v1/pais`, `public.pais`), com o nome no idioma do app (header `x-idioma`).
class PaisModel {
  const PaisModel({required this.paisId, required this.paisIso2, required this.paisNome, this.paisSeq});

  /// Código numérico ISO 3166-1 (Brasil = [kBrasil]).
  final int paisId;

  /// Código ISO 3166-1 alfa-2 (ex.: `BR`).
  final String paisIso2;
  final String paisNome;

  /// Ordem dos preferidos no topo da lista; nulo para os demais.
  final int? paisSeq;

  /// `pais_id` do Brasil.
  static const kBrasil = 76;

  /// `pais_iso2` do Brasil.
  static const kBrasilIso2 = 'BR';

  bool get brasil => paisIso2 == kBrasilIso2;

  factory PaisModel.fromJson(Map<String, dynamic> json) => PaisModel(
    paisId: JsonReader.inteiro(json, 'paisId', 'pais_id'),
    paisIso2: JsonReader.texto(json, 'paisIso2', 'pais_iso2'),
    paisNome: JsonReader.texto(json, 'paisNome', 'pais_nome'),
    paisSeq: JsonReader.inteiroOpcional(json, 'paisSeq', 'pais_seq'),
  );
}
