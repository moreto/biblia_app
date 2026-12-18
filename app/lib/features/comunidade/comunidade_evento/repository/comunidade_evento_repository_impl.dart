import 'dart:typed_data';

import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_evento_model.dart';
import 'comunidade_evento_repository.dart';

class ComunidadeEventoRepositoryImpl implements ComunidadeEventoRepository {
  ComunidadeEventoRepositoryImpl({ArquivoEnvio? envio}) : _envio = envio ?? ArquivoEnvio();

  /// Envio do conteúdo dos arquivos direto ao armazenamento (fora da API).
  final ArquivoEnvio _envio;

  @override
  Future<Result<EventosComunidadeModel>> listar(int comuId, {DateTime? de, DateTime? ate}) => _request(
    ApiCore.comunidadeEvento,
    Verb.get,
    pathParam: comuId,
    queryParam: de == null && ate == null
        ? null
        : {'de': ?(de == null ? null : eventoInstante(de)), 'ate': ?(ate == null ? null : eventoInstante(ate))},
    converter: (value) => value is Map ? EventosComunidadeModel.fromJson(Map<String, dynamic>.from(value)) : null,
  );

  @override
  Future<Result<List<EventoOcorrenciaModel>>> proximos({int? dias}) => _request(
    ApiCore.comunidadeEventoProximos,
    Verb.get,
    queryParam: dias == null ? null : {'dias': dias},
    converter: (value) => _lista(value, EventoOcorrenciaModel.fromJson),
  );

  @override
  Future<Result<EventoResumoModel>> resumo(int comuId) => _request(
    ApiCore.comunidadeEvento,
    Verb.get,
    pathParam: '$comuId/resumo',
    converter: (value) => value is Map ? EventoResumoModel.fromJson(Map<String, dynamic>.from(value)) : null,
  );

  @override
  Future<Result<ComunidadeEventoModel>> salvar(ComunidadeEventoModel evento, {bool avisar = false}) => _request(
    ApiCore.comunidadeEvento,
    evento.ceveId == null ? Verb.post : Verb.put,
    body: evento.toJson(avisar: avisar && evento.ceveId == null),
    converter: (value) => value is Map ? ComunidadeEventoModel.fromJson(Map<String, dynamic>.from(value)) : null,
  );

  @override
  Future<Result<void>> excluir(int ceveId) =>
      _request(ApiCore.comunidadeEvento, Verb.delete, pathParam: ceveId, converter: _vazio);

  @override
  Future<Result<void>> cancelar(int ceveId, {required bool cancelado, bool avisar = false}) => _request(
    ApiCore.comunidadeEventoCancelar,
    Verb.put,
    body: {'ceveId': ceveId, 'cancelado': cancelado, if (avisar && cancelado) 'avisar': true},
    converter: _vazio,
  );

  @override
  Future<Result<void>> alterarData(
    int ceveId,
    DateTime ocorrencia, {
    bool cancelada = false,
    DateTime? inicio,
    DateTime? fim,
    bool restaurar = false,
  }) => _request(
    ApiCore.comunidadeEventoData,
    Verb.put,
    body: {
      'ceveId': ceveId,
      'ocorrencia': eventoInstante(ocorrencia),
      if (restaurar)
        'restaurar': true
      else if (inicio != null) ...{
        'inicio': eventoInstante(inicio),
        'fim': fim == null ? null : eventoInstante(fim),
      } else
        'cancelada': cancelada,
    },
    converter: _vazio,
  );

  @override
  Future<Result<bool>> responder(int ceveId, DateTime ocorrencia, String resposta) => _request(
    ApiCore.comunidadeEventoPresenca,
    Verb.put,
    body: {'ceveId': ceveId, 'ocorrencia': eventoInstante(ocorrencia), 'resposta': resposta},
    converter: (value) => value is Map ? (value['ceprEspera'] ?? value['cepr_espera']) == true : null,
  );

  @override
  Future<Result<List<EventoPresencaModel>>> presencas(int ceveId, DateTime ocorrencia) => _request(
    ApiCore.comunidadeEventoPresenca,
    Verb.get,
    pathParam: ceveId,
    queryParam: {'ocorrencia': eventoInstante(ocorrencia)},
    converter: (value) => _lista(value, EventoPresencaModel.fromJson),
  );

  @override
  Future<Result<void>> checkin(int ceveId, DateTime ocorrencia, int usuaId, {required bool presente}) => _request(
    ApiCore.comunidadeEventoCheckin,
    Verb.put,
    body: {'ceveId': ceveId, 'ocorrencia': eventoInstante(ocorrencia), 'usuaId': usuaId, 'presente': presente},
    converter: _vazio,
  );

  @override
  Future<Result<List<EventoArquivoModel>>> arquivos(int ceveId) => _request(
    ApiCore.comunidadeEventoArquivo,
    Verb.get,
    pathParam: ceveId,
    converter: (value) => _lista(value, EventoArquivoModel.fromJson),
  );

  @override
  Future<Result<EventoArquivoModel>> enviarArquivo(
    int ceveId, {
    required String nome,
    required String tipo,
    required Uint8List bytes,
    bool capa = false,
    String? texto,
  }) async {
    final reserva = await _request(
      ApiCore.comunidadeEventoArquivoEnvio,
      Verb.post,
      body: {'ceveId': ceveId, 'tipo': tipo, 'tamanho': bytes.length},
      converter: (value) => value is Map && value['caminho'] is String && value['url'] is String
          ? (caminho: value['caminho'] as String, url: value['url'] as String)
          : null,
    );
    switch (reserva) {
      case Error(:final error):
        return Result.error(error);
      case Ok(value: (:final caminho, :final url)):
        final envio = await _envio.enviar(url, bytes, tipo);
        if (envio case Error(:final error)) return Result.error(error);
        return _request(
          ApiCore.comunidadeEventoArquivo,
          Verb.post,
          body: {'ceveId': ceveId, 'caminho': caminho, 'nome': nome, 'capa': capa, 'texto': ?texto},
          converter: (value) => value is Map ? EventoArquivoModel.fromJson(Map<String, dynamic>.from(value)) : null,
        );
    }
  }

  @override
  Future<Result<void>> definirCapa(int cearId, {required bool capa}) => _request(
    ApiCore.comunidadeEventoArquivoCapa,
    Verb.put,
    body: {'cearId': cearId, 'capa': capa},
    converter: _vazio,
  );

  @override
  Future<Result<void>> alterarTexto(int cearId, String texto) => _request(
    ApiCore.comunidadeEventoArquivoTexto,
    Verb.put,
    body: {'cearId': cearId, 'texto': texto},
    converter: _vazio,
  );

  @override
  Future<Result<void>> excluirArquivo(int cearId) =>
      _request(ApiCore.comunidadeEventoArquivo, Verb.delete, pathParam: cearId, converter: _vazio);

  static List<T>? _lista<T>(Object? value, T Function(Map<String, dynamic>) fromJson) => value is List
      ? [
          for (final item in value)
            if (item is Map) fromJson(Map<String, dynamic>.from(item)),
        ]
      : null;

  /// Respostas sem conteúdo útil para o app: qualquer valor serve.
  static bool _vazio(Object? value) => true;

  /// Chama a API e converte a resposta; resposta fora do formato: `respostaApiInvalida`.
  static Future<Result<T>> _request<T>(
    ApiCore api,
    Verb verb, {
    required T? Function(Object? value) converter,
    Object? pathParam,
    Object? queryParam,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await DioProvider.of(api)
          .request(verb: verb, pathParam: pathParam, queryParam: queryParam, body: body);
      switch (response) {
        case Ok(:final value):
          final convertido = converter(value);
          return convertido == null
              ? Result.error(HandledException(message: 'respostaApiInvalida'))
              : Result.ok(convertido);
        case Error(:final error):
          return Result.error(error);
      }
    } on FormatException {
      return Result.error(HandledException(message: 'respostaApiInvalida'));
    } on TypeError {
      return Result.error(HandledException(message: 'respostaApiInvalida'));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
