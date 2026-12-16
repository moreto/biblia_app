import '../biblia/json_reader.dart';

/// País (`GET /v1/pais`, `pais.pais`), com o nome no idioma do app (header `x-idioma`) e o formato do código postal
/// (dados de endereço do Google, libaddressinput).
class PaisModel {
  const PaisModel({
    required this.paisId,
    required this.paisIso2,
    required this.paisNome,
    this.paisSeq,
    this.cepRegex,
    this.cepObrigatorio = false,
  });

  /// Código numérico ISO 3166-1 (Brasil = [kBrasil]).
  final int paisId;

  /// Código ISO 3166-1 alfa-2 (ex.: `BR`).
  final String paisIso2;
  final String paisNome;

  /// Ordem dos preferidos no topo da lista; nulo para os demais.
  final int? paisSeq;

  /// Expressão regular do código postal (texto inteiro, sem diferenciar maiúsculas); nula se o país não tem formato.
  final String? cepRegex;

  /// Código postal obrigatório nos endereços do país.
  final bool cepObrigatorio;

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
    cepRegex: JsonReader.textoOpcional(json, 'paisCepRegex', 'pais_cep_regex'),
    cepObrigatorio: JsonReader.booleanoOpcional(json, 'paisCepObrigatorio', 'pais_cep_obrigatorio') ?? false,
  );
}
