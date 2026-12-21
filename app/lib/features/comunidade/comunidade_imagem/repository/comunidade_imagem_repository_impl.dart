import 'dart:typed_data';

import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_imagem_model.dart';
import 'comunidade_imagem_repository.dart';

class ComunidadeImagemRepositoryImpl implements ComunidadeImagemRepository {
  ComunidadeImagemRepositoryImpl({ArquivoEnvio? envio}) : _envio = envio ?? ArquivoEnvio();

  /// Envio do conteúdo das imagens direto ao armazenamento (fora da API).
  final ArquivoEnvio _envio;

  @override
  Future<Result<ComunidadeImagensModel>> listar(int comuId) => _request(
    ApiCore.comunidadeImagem,
    Verb.get,
    pathParam: comuId,
    converter: (value) => value is Map ? ComunidadeImagensModel.fromJson(Map<String, dynamic>.from(value)) : null,
  );

  @override
  Future<Result<ComunidadeImagemModel>> enviar(
    int comuId, {
    required String tipo,
    required Uint8List bytes,
    String? texto,
  }) async {
    final reserva = await _request(
      ApiCore.comunidadeImagemEnvio,
      Verb.post,
      body: {'comuId': comuId, 'tipo': tipo, 'tamanho': bytes.length},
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
          ApiCore.comunidadeImagem,
          Verb.post,
          body: {'comuId': comuId, 'caminho': caminho, 'texto': ?texto},
          converter: (value) => value is Map ? ComunidadeImagemModel.fromJson(Map<String, dynamic>.from(value)) : null,
        );
    }
  }

  @override
  Future<Result<void>> definirCapa(int cimaId, {required bool capa}) =>
      _request(ApiCore.comunidadeImagemCapa, Verb.put, body: {'cimaId': cimaId, 'capa': capa}, converter: _vazio);

  @override
  Future<Result<void>> alterarTexto(int cimaId, String texto) =>
      _request(ApiCore.comunidadeImagemTexto, Verb.put, body: {'cimaId': cimaId, 'texto': texto}, converter: _vazio);

  @override
  Future<Result<void>> excluir(int cimaId) =>
      _request(ApiCore.comunidadeImagem, Verb.delete, pathParam: cimaId, converter: _vazio);

  /// Respostas sem conteúdo útil para o app: qualquer valor serve.
  static bool _vazio(Object? value) => true;

  /// Chama a API e converte a resposta; resposta fora do formato: `respostaApiInvalida`.
  static Future<Result<T>> _request<T>(
    ApiCore api,
    Verb verb, {
    required T? Function(Object? value) converter,
    Object? pathParam,
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await DioProvider.of(api).request(verb: verb, pathParam: pathParam, body: body);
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
