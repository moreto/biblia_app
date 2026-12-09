import 'package:commons/commons.dart';

import '../../../../../data/model/versiculo/versiculo_model.dart';

abstract class VersiculoRepository {
  /// Um versículo sorteado pela API (`GET /v1/versiculo/aleatorio[/:versaId]`); cada chamada faz um novo sorteio.
  /// Com [versaId], só nessa versão; sem, entre todas.
  Future<Result<VersiculoModel>> aleatorio({int? versaId});
}
