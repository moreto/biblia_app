import 'package:commons/commons.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/usuario/usuario_resumo_model.dart';

abstract class ComunidadeHumanogramaRepository {
  /// Liderança da comunidade, com o nome do cargo (`GET /v1/comunidade-humanograma-dto/:comuId`).
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId);

  /// Cargos do catálogo (`GET /v1/comunidade-humanograma-cargo`).
  Future<Result<List<ComunidadeHumanogramaCargoModel>>> cargos();

  /// Usuários do app cujo nome ou nome de usuário contém [texto] (`GET /v1/usuario/busca`; não traz o logado).
  Future<Result<List<UsuarioResumoModel>>> buscarUsuarios(String texto);

  /// Inclui a pessoa (`POST /v1/comunidade-humanograma`).
  Future<Result<ComunidadeHumanogramaModel>> incluir(ComunidadeHumanogramaModel pessoa);

  /// Altera a pessoa pelo `chumId` (`PUT /v1/comunidade-humanograma`).
  Future<Result<ComunidadeHumanogramaModel>> alterar(ComunidadeHumanogramaModel pessoa);

  /// Exclui a pessoa (`DELETE /v1/comunidade-humanograma/:chumId`).
  Future<Result<void>> excluir(int chumId);
}
