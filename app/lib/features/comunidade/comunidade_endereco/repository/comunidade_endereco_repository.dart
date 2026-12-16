import 'package:commons/commons.dart';

import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';

abstract class ComunidadeEnderecoRepository {
  /// Endereços da comunidade, com município e UF (`GET /v1/comunidade-endereco/:comuId`).
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId);

  /// Países, com o nome no idioma do app e os preferidos primeiro (`GET /v1/pais`).
  Future<Result<List<PaisModel>>> paises();

  /// Estados do país (`GET /v1/estado?paisId=`).
  Future<Result<List<EstadoModel>>> estados(int paisId);

  /// Municípios do estado (`GET /v1/municipio/:estaId`).
  Future<Result<List<MunicipioModel>>> municipios(int estaId);

  /// Inclui o endereço (`POST /v1/comunidade-endereco`).
  Future<Result<ComunidadeEnderecoModel>> incluir(ComunidadeEnderecoModel endereco);

  /// Altera o endereço pelo `cendId` (`PUT /v1/comunidade-endereco`).
  Future<Result<ComunidadeEnderecoModel>> alterar(ComunidadeEnderecoModel endereco);

  /// Exclui o endereço (`DELETE /v1/comunidade-endereco/:cendId`).
  Future<Result<void>> excluir(int cendId);
}
