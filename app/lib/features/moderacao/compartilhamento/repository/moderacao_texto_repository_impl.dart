import 'package:commons/commons.dart';
import 'package:service/service.dart';

import 'moderacao_texto_repository.dart';

class ModeracaoTextoRepositoryImpl implements ModeracaoTextoRepository {
  @override
  Future<Result<String>> verificar(String texto) async {
    try {
      final response = await DioProvider.of(ApiCore.moderacaoTexto).request(verb: Verb.post, body: {'texto': texto});
      switch (response) {
        case Ok(value: {'texto': final String limpo}):
          return Result.ok(limpo);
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
