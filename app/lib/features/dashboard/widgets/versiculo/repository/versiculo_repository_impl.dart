import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../../data/model/versiculo/versiculo_model.dart';
import 'versiculo_repository.dart';

class VersiculoRepositoryImpl implements VersiculoRepository {
  /// Endpoint do sorteio: [ApiCore.versiculoAleatorio] na dashboard (área logada) ou
  /// [ApiCore.versiculoAleatorioPublico] na home (sem login).
  const VersiculoRepositoryImpl({this.api = ApiCore.versiculoAleatorio});

  final ApiCore api;

  @override
  Future<Result<VersiculoModel>> aleatorio({int? versaId}) async {
    try {
      final response = await DioProvider.of(api).request(verb: Verb.get, pathParam: versaId);
      switch (response) {
        case Ok(value: final value) when value is Map:
          return Result.ok(VersiculoModel.fromJson(Map<String, dynamic>.from(value)));
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } on FormatException {
      return Result.error(HandledException(message: 'formatoVersiculoInvalido'));
    } on TypeError {
      return Result.error(HandledException(message: 'formatoVersiculoInvalido'));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
