import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import 'denuncia_repository.dart';

class DenunciaRepositoryImpl implements DenunciaRepository {
  @override
  Future<Result<int>> denunciar(DenunciaBodyModel body) async {
    try {
      final response = await DioProvider.of(ApiCore.denuncia).request(verb: Verb.post, body: body.toJson());
      switch (response) {
        case Ok(value: final Map value):
          final modeId = value['modeId'];
          if (modeId is num) return Result.ok(modeId.toInt());
          return Result.error(HandledException(message: 'respostaApiInvalida'));
        case Ok():
          return Result.error(HandledException(message: 'respostaApiInvalida'));
        case Error(error: final error):
          return Result.error(error);
      }
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
