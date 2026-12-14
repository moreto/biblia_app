import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import 'moderacao_fila_repository.dart';

class ModeracaoFilaRepositoryImpl implements ModeracaoFilaRepository {
  /// Resposta da API fora do formato esperado.
  static const kFormatoInvalido = 'respostaApiInvalida';

  @override
  Future<Result<List<ModeracaoItemModel>>> fila(ModeracaoStatus status, {int limite = 100}) async {
    try {
      final response = await DioProvider.of(ApiCore.moderacao)
          .request(verb: Verb.get, queryParam: {'status': status.valor, 'limite': '$limite'});
      switch (response) {
        case Ok(value: final List value):
          return Result.ok([
            for (final item in value)
              if (item is Map)
                ModeracaoItemModel.fromJson(Map<String, dynamic>.from(item))
              else
                throw const FormatException(kFormatoInvalido),
          ]);
        case Ok():
          return Result.error(HandledException(message: kFormatoInvalido));
        case Error(error: final error):
          return Result.error(error);
      }
    } on FormatException {
      return Result.error(HandledException(message: kFormatoInvalido));
    } on TypeError {
      return Result.error(HandledException(message: kFormatoInvalido));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  @override
  Future<Result<void>> decidir(ModeracaoDecisaoBodyModel body) async {
    try {
      final response = await DioProvider.of(ApiCore.moderacao).request(verb: Verb.put, body: body.toJson());
      return switch (response) {
        Ok() => const Result.ok(null),
        Error(error: final error) => Result.error(error),
      };
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
