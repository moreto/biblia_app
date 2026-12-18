import 'package:commons/commons.dart';

import '../../../../../data/model/versiculo/versiculo_model.dart';

abstract class VersiculoRepository {
  /// Um versículo sorteado pela API (`GET /v1/versiculo/aleatorio[/:versaId]`); cada chamada faz um novo sorteio.
  /// No idioma do app (header `x-idioma`): na versão [versaId], se for desse idioma; senão, entre todas as dele.
  Future<Result<VersiculoModel>> aleatorio({int? versaId});
}
