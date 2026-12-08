import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/biblia/versiculo_texto_model.dart';

/// Busca de texto na Bíblia (`GET /v1/biblia/busca/:versaId?texto=&livrId=&limite=&offset=`).
abstract interface class BuscaBibliaRepository {
  /// Versículos da versão que contêm [texto] (sem diferenciar acentos e maiúsculas), na ordem da Bíblia; com
  /// [livrId], só nesse livro. Lista vazia se não houver.
  Future<Result<List<VersiculoTextoModel>>> buscar(
    int versaId,
    String texto, {
    int? livrId,
    required int limite,
    required int offset,
  });
}

class BuscaBibliaRepositoryImpl implements BuscaBibliaRepository {
  @override
  Future<Result<List<VersiculoTextoModel>>> buscar(
    int versaId,
    String texto, {
    int? livrId,
    required int limite,
    required int offset,
  }) async {
    try {
      final response = await DioProvider.of(ApiCore.bibliaBusca).request(
        verb: Verb.get,
        pathParam: versaId,
        queryParam: {'texto': texto, 'limite': '$limite', 'offset': '$offset', if (livrId != null) 'livrId': '$livrId'},
      );
      return switch (response) {
        Ok(value: final List<dynamic> lista) => Result.ok([
          for (final item in lista)
            if (item is Map) VersiculoTextoModel.fromJson(Map<String, dynamic>.from(item)),
        ]),
        Ok() => Result.error(HandledException(message: 'respostaApiInvalida')),
        Error(error: final error) => Result.error(error),
      };
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
