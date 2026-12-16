import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/usuario/usuario_resumo_model.dart';
import 'comunidade_humanograma_repository.dart';

class ComunidadeHumanogramaRepositoryImpl implements ComunidadeHumanogramaRepository {
  @override
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) => _lista(
    DioProvider.of(ApiCore.comunidadeHumanogramaDto).request(verb: Verb.get, pathParam: comuId),
    ComunidadeHumanogramaModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeHumanogramaCargoModel>>> cargos() => _lista(
    DioProvider.of(ApiCore.comunidadeHumanogramaCargo).request(verb: Verb.get),
    ComunidadeHumanogramaCargoModel.fromJson,
  );

  @override
  Future<Result<List<UsuarioResumoModel>>> buscarUsuarios(String texto) => _lista(
    DioProvider.of(ApiCore.usuarioBusca).request(verb: Verb.get, queryParam: {'texto': texto}),
    UsuarioResumoModel.fromJson,
  );

  @override
  Future<Result<ComunidadeHumanogramaModel>> incluir(ComunidadeHumanogramaModel pessoa) => _gravar(Verb.post, pessoa);

  @override
  Future<Result<ComunidadeHumanogramaModel>> alterar(ComunidadeHumanogramaModel pessoa) => _gravar(Verb.put, pessoa);

  @override
  Future<Result<void>> excluir(int chumId) async {
    try {
      final response = await DioProvider.of(ApiCore.comunidadeHumanograma)
          .request(verb: Verb.delete, pathParam: chumId);
      return switch (response) {
        Ok() => const Result.ok(null),
        Error(error: final error) => Result.error(error),
      };
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// POST/PUT com o corpo de [ComunidadeHumanogramaModel.toJson]; devolve o registro gravado (sem os nomes do
  /// usuário e do cargo).
  Future<Result<ComunidadeHumanogramaModel>> _gravar(Verb verb, ComunidadeHumanogramaModel pessoa) async {
    try {
      final response = await DioProvider.of(ApiCore.comunidadeHumanograma).request(verb: verb, body: pessoa.toJson());
      switch (response) {
        case Ok(value: final value) when value is Map:
          return Result.ok(ComunidadeHumanogramaModel.fromJson(Map<String, dynamic>.from(value)));
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } on FormatException {
      return Result.error(HandledException(message: kFormatoInvalido));
    } on TypeError {
      return Result.error(HandledException(message: kFormatoInvalido));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  Future<Result<List<T>>> _lista<T>(Future<Result> requisicao, T Function(Map<String, dynamic>) fromJson) async {
    try {
      final response = await requisicao;
      switch (response) {
        case Ok(value: final value) when value is List:
          return Result.ok(
            value
                .map((item) {
                  if (item is! Map) throw const FormatException(kFormatoInvalido);
                  return fromJson(Map<String, dynamic>.from(item));
                })
                .toList(growable: false),
          );
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } on FormatException {
      return Result.error(HandledException(message: kFormatoInvalido));
    } on TypeError {
      return Result.error(HandledException(message: kFormatoInvalido));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Resposta da API fora do formato do [ComunidadeHumanogramaModel].
  static const kFormatoInvalido = 'formatoLiderancaInvalido';
}
