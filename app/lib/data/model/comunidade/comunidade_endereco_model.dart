import '../biblia/json_reader.dart';

/// Endereço de uma comunidade (`biblia.comunidade_endereco`), como devolvido por `/v1/comunidade-endereco/:comuId`.
///
/// Padrão internacional (UPU S42 / ISO 19160): a cidade vem da lista ([muniId]) ou em texto ([cendCidade], com
/// [muniId] nulo); o estado, da lista ([estaId]) ou em texto ([cendEstado]); o país ([paisId]) é do endereço.
/// [muniNome] e [estaNome] são os nomes para exibir (da lista ou o texto); [estaSigla] e [paisIso2]/[paisNome] (no
/// idioma do app) vêm de `pais.estado` e `pais.pais` (nulos se a API não os devolver).
///
/// [cendCep] é o CEP no Brasil e o código postal nos demais países; [cendNumero] é texto ("123-A", "S/N").
class ComunidadeEnderecoModel {
  const ComunidadeEnderecoModel({
    this.cendId,
    required this.comuId,
    required this.cendCep,
    required this.cendLogradouro,
    this.cendNumero,
    this.cendComplemento,
    this.cendBairro,
    this.muniId,
    this.muniNome,
    this.cendCidade,
    this.cendEstado,
    this.cendLatitude,
    this.cendLongitude,
    this.estaId,
    this.estaSigla,
    this.estaNome,
    this.paisId,
    this.paisIso2,
    this.paisNome,
  });

  /// Nulo enquanto o endereço não foi gravado.
  final int? cendId;
  final int comuId;
  final String cendCep;
  final String cendLogradouro;
  final String? cendNumero;
  final String? cendComplemento;
  final String? cendBairro;

  /// Município da lista; nulo quando a cidade está em [cendCidade].
  final int? muniId;

  /// Nome da cidade para exibir: o do município da lista ou [cendCidade].
  final String? muniNome;

  /// Cidade em texto, quando não está na lista.
  final String? cendCidade;

  /// Estado em texto, quando não está na lista.
  final String? cendEstado;

  /// Coordenadas (WGS 84), as duas ou nenhuma.
  final double? cendLatitude;
  final double? cendLongitude;

  /// Estado da lista (o do município, se houver; para a seleção no formulário).
  final int? estaId;
  final String? estaSigla;

  /// Nome do estado para exibir: o da lista ou [cendEstado] (fora do Brasil aparece no lugar da sigla, que é um
  /// código do GeoNames).
  final String? estaNome;

  /// País do endereço (para a seleção no formulário, a regra do código postal e a busca no mapa).
  final int? paisId;

  /// Código ISO alfa-2 do país (ex.: `BR`).
  final String? paisIso2;
  final String? paisNome;

  factory ComunidadeEnderecoModel.fromJson(Map<String, dynamic> json) => ComunidadeEnderecoModel(
    cendId: JsonReader.inteiroOpcional(json, 'cendId', 'cend_id'),
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    cendCep: JsonReader.textoOpcional(json, 'cendCep', 'cend_cep') ?? '',
    cendLogradouro: JsonReader.texto(json, 'cendLogradouro', 'cend_logradouro'),
    cendNumero: JsonReader.textoOpcional(json, 'cendNumero', 'cend_numero'),
    cendComplemento: JsonReader.textoOpcional(json, 'cendComplemento', 'cend_complemento'),
    cendBairro: JsonReader.textoOpcional(json, 'cendBairro', 'cend_bairro'),
    muniId: JsonReader.inteiroOpcional(json, 'muniId', 'muni_id'),
    muniNome: JsonReader.textoOpcional(json, 'muniNome', 'muni_nome'),
    cendCidade: JsonReader.textoOpcional(json, 'cendCidade', 'cend_cidade'),
    cendEstado: JsonReader.textoOpcional(json, 'cendEstado', 'cend_estado'),
    cendLatitude: JsonReader.decimalOpcional(json, 'cendLatitude', 'cend_latitude'),
    cendLongitude: JsonReader.decimalOpcional(json, 'cendLongitude', 'cend_longitude'),
    estaId: JsonReader.inteiroOpcional(json, 'estaId', 'esta_id'),
    estaSigla: JsonReader.textoOpcional(json, 'estaSigla', 'esta_sigla'),
    estaNome: JsonReader.textoOpcional(json, 'estaNome', 'esta_nome'),
    paisId: JsonReader.inteiroOpcional(json, 'paisId', 'pais_id'),
    paisIso2: JsonReader.textoOpcional(json, 'paisIso2', 'pais_iso2'),
    paisNome: JsonReader.textoOpcional(json, 'paisNome', 'pais_nome'),
  );

  /// Corpo do POST/PUT (campos nulos são removidos pelo DioProvider).
  Map<String, dynamic> toJson() => {
    'cendId': cendId,
    'comuId': comuId,
    'cendCep': cendCep,
    'cendLogradouro': cendLogradouro,
    'cendNumero': cendNumero,
    'cendComplemento': cendComplemento,
    'cendBairro': cendBairro,
    'muniId': muniId,
    'paisId': paisId,
    'estaId': estaId,
    'cendCidade': cendCidade,
    'cendEstado': cendEstado,
    'cendLatitude': cendLatitude,
    'cendLongitude': cendLongitude,
  };
}
