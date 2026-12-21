import '../biblia/json_reader.dart';

/// Comunidade encontrada por estado/cidade (`GET /v1/comunidade?estaId=&muniId=`) ou da qual o usuário participa
/// (`GET /v1/comunidade/participo`): dados da comunidade, do tipo (nome e ícone `ctip_icone`), da denominação e de um
/// endereço (o que atendeu ao filtro ou, em "participo", o primeiro; sem endereço, os campos dele vêm nulos).
class ComunidadeLocalModel {
  const ComunidadeLocalModel({
    required this.comuId,
    required this.comuNome,
    this.usuaId,
    this.ctipNome,
    this.ctipIcone,
    this.cdenNome,
    this.cendLogradouro,
    this.cendNumero,
    this.cendComplemento,
    this.cendBairro,
    this.cendCep,
    this.muniId,
    this.muniNome,
    this.estaId,
    this.estaSigla,
    this.estaNome,
    this.paisId,
    this.paisIso2,
    this.paisNome,
    this.capaUrl,
  });

  final int comuId;
  final String comuNome;

  /// Quem criou a comunidade (`comunidade.usua_id`); nulo se a API não devolver.
  final int? usuaId;
  final String? ctipNome;

  /// Chave MDI do ícone do tipo (`IconsMap.mdiIcons`); nula se o tipo não tiver.
  final String? ctipIcone;
  final String? cdenNome;
  final String? cendLogradouro;

  /// Número do endereço, em texto ("123-A", "S/N").
  final String? cendNumero;
  final String? cendComplemento;
  final String? cendBairro;
  final String? cendCep;
  final int? muniId;
  final String? muniNome;
  final int? estaId;
  final String? estaSigla;

  /// Nome do estado (fora do Brasil aparece no lugar da sigla, que é um código do GeoNames).
  final String? estaNome;

  /// País do endereço: id, código ISO alfa-2 e nome no idioma do app.
  final int? paisId;
  final String? paisIso2;
  final String? paisNome;

  /// URL da imagem de capa; nula sem capa.
  final String? capaUrl;

  factory ComunidadeLocalModel.fromJson(Map<String, dynamic> json) => ComunidadeLocalModel(
    comuId: JsonReader.inteiro(json, 'comuId', 'comu_id'),
    comuNome: JsonReader.texto(json, 'comuNome', 'comu_nome'),
    usuaId: JsonReader.inteiroOpcional(json, 'usuaId', 'usua_id'),
    ctipNome: JsonReader.textoOpcional(json, 'ctipNome', 'ctip_nome'),
    ctipIcone: JsonReader.textoOpcional(json, 'ctipIcone', 'ctip_icone'),
    cdenNome: JsonReader.textoOpcional(json, 'cdenNome', 'cden_nome'),
    cendLogradouro: JsonReader.textoOpcional(json, 'cendLogradouro', 'cend_logradouro'),
    cendNumero: JsonReader.textoOpcional(json, 'cendNumero', 'cend_numero'),
    cendComplemento: JsonReader.textoOpcional(json, 'cendComplemento', 'cend_complemento'),
    cendBairro: JsonReader.textoOpcional(json, 'cendBairro', 'cend_bairro'),
    cendCep: JsonReader.textoOpcional(json, 'cendCep', 'cend_cep'),
    muniId: JsonReader.inteiroOpcional(json, 'muniId', 'muni_id'),
    muniNome: JsonReader.textoOpcional(json, 'muniNome', 'muni_nome'),
    estaId: JsonReader.inteiroOpcional(json, 'estaId', 'esta_id'),
    estaSigla: JsonReader.textoOpcional(json, 'estaSigla', 'esta_sigla'),
    estaNome: JsonReader.textoOpcional(json, 'estaNome', 'esta_nome'),
    paisId: JsonReader.inteiroOpcional(json, 'paisId', 'pais_id'),
    paisIso2: JsonReader.textoOpcional(json, 'paisIso2', 'pais_iso2'),
    paisNome: JsonReader.textoOpcional(json, 'paisNome', 'pais_nome'),
    capaUrl: JsonReader.textoOpcional(json, 'capaUrl', 'capa_url'),
  );
}
