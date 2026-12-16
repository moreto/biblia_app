import 'package:commons/commons.dart';

import '../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../../data/model/comunidade/comunidade_solicitacao_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';

abstract class ComunidadeListaRepository {
  /// Países, com o nome no idioma do app e os preferidos primeiro (`GET /v1/pais`).
  Future<Result<List<PaisModel>>> paises();

  /// Estados do país (`GET /v1/estado?paisId=`).
  Future<Result<List<EstadoModel>>> estados(int paisId);

  /// Municípios do estado (`GET /v1/municipio/:estaId`).
  Future<Result<List<MunicipioModel>>> municipios(int estaId);

  /// Comunidades de todos os usuários com endereço no estado e, se informado, no município
  /// (`GET /v1/comunidade?estaId=&muniId=`).
  Future<Result<List<ComunidadeLocalModel>>> comunidades({required int estaId, int? muniId});

  /// Comunidades em que o usuário logado tem vínculo ativo, com tipo, denominação e o primeiro endereço
  /// (`GET /v1/comunidade/participo`).
  Future<Result<List<ComunidadeLocalModel>>> participo();

  /// Endereços da comunidade (`GET /v1/comunidade-endereco/:comuId`).
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId);

  /// Contatos da comunidade (`GET /v1/comunidade-contato/:comuId`).
  Future<Result<List<ComunidadeContatoModel>>> contatos(int comuId);

  /// Humanograma (pessoas e cargos) da comunidade (`GET /v1/comunidade-humanograma-dto/:comuId`).
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId);

  /// Usuários vinculados à comunidade (`GET /v1/comunidade-usuario/:comuId`); usado só para contar os ativos.
  Future<Result<List<ComunidadeUsuarioModel>>> usuarios(int comuId);

  /// Pedidos para entrar feitos pelo usuário logado, do mais recente (`GET /v1/comunidade-solicitacao/minhas`).
  Future<Result<List<ComunidadeSolicitacaoModel>>> minhasSolicitacoes();

  /// Pede para entrar na comunidade (`POST /v1/comunidade-solicitacao`).
  Future<Result<ComunidadeSolicitacaoModel>> solicitar(int comuId, String? mensagem);

  /// Desiste do pedido pendente (`DELETE /v1/comunidade-solicitacao/:csolId`).
  Future<Result<void>> cancelarSolicitacao(int csolId);

  /// Envia [texto] à pessoa da liderança [chumId], que recebe por e-mail e nas mensagens do app
  /// (`POST /v1/comunidade-humanograma/mensagem`).
  Future<Result<void>> enviarMensagemLideranca(int chumId, String texto);
}
