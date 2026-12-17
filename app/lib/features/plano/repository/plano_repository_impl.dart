import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../data/model/plano/plano_model.dart';
import 'plano_repository.dart';

class PlanoRepositoryImpl implements PlanoRepository {
  const PlanoRepositoryImpl();

  @override
  Future<Result<List<PlanoModel>>> planos(String tipo) => _request(
    ApiCore.plano,
    Verb.get,
    queryParam: {'tipo': tipo},
    converter: (value) => value is List
        ? [
            for (final item in value)
              if (item is Map) PlanoModel.fromJson(Map<String, dynamic>.from(item)),
          ]
        : null,
  );

  @override
  Future<Result<PlanoVigenteModel>> vigente() => _request(ApiCore.planoVigente, Verb.get, converter: _vigente);

  @override
  Future<Result<PlanoVigenteModel>> vigenteComunidade(int comuId) =>
      _request(ApiCore.planoComunidade, Verb.get, pathParam: comuId, converter: _vigente);

  @override
  Future<Result<PlanoVigenteModel>> registrar({
    required String loja,
    required String produto,
    required String compra,
  }) => _request(
    ApiCore.planoAssinatura,
    Verb.post,
    body: {'loja': loja, 'produto': produto, 'compra': compra},
    timeout: 60,
    converter: _vigente,
  );

  static PlanoVigenteModel? _vigente(Object? value) =>
      value is Map ? PlanoVigenteModel.fromJson(Map<String, dynamic>.from(value)) : null;

  /// Chama a API e converte a resposta; resposta fora do formato: `respostaApiInvalida`.
  static Future<Result<T>> _request<T>(
    ApiCore api,
    Verb verb, {
    required T? Function(Object? value) converter,
    Object? pathParam,
    Object? queryParam,
    Map<String, dynamic>? body,
    int timeout = 30,
  }) async {
    try {
      final response = await DioProvider.of(api)
          .request(verb: verb, pathParam: pathParam, queryParam: queryParam, body: body, timeout: timeout);
      switch (response) {
        case Ok(:final value):
          final convertido = converter(value);
          return convertido == null
              ? Result.error(HandledException(message: 'respostaApiInvalida'))
              : Result.ok(convertido);
        case Error(:final error):
          return Result.error(error);
      }
    } on TypeError {
      return Result.error(HandledException(message: 'respostaApiInvalida'));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
