import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../../data/model/comunidade/comunidade_solicitacao_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';
import 'comunidade_lista_repository.dart';

class ComunidadeListaRepositoryImpl implements ComunidadeListaRepository {
  @override
  Future<Result<List<PaisModel>>> paises() =>
      _lista(DioProvider.of(ApiCore.pais).request(verb: Verb.get), PaisModel.fromJson);

  @override
  Future<Result<List<EstadoModel>>> estados(int paisId) => _lista(
    DioProvider.of(ApiCore.estado).request(verb: Verb.get, queryParam: {'paisId': '$paisId'}),
    EstadoModel.fromJson,
  );

  @override
  Future<Result<List<MunicipioModel>>> municipios(int estaId) =>
      _lista(DioProvider.of(ApiCore.municipio).request(verb: Verb.get, pathParam: estaId), MunicipioModel.fromJson);

  @override
  Future<Result<List<ComunidadeLocalModel>>> comunidades({required int estaId, int? muniId}) => _lista(
    DioProvider.of(ApiCore.comunidade)
        .request(verb: Verb.get, queryParam: {'estaId': '$estaId', if (muniId != null) 'muniId': '$muniId'}),
    ComunidadeLocalModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeLocalModel>>> participo() => _lista(
    DioProvider.of(ApiCore.comunidade).request(verb: Verb.get, pathParam: 'participo'),
    ComunidadeLocalModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId) => _lista(
    DioProvider.of(ApiCore.comunidadeEndereco).request(verb: Verb.get, pathParam: comuId),
    ComunidadeEnderecoModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeContatoModel>>> contatos(int comuId) => _lista(
    DioProvider.of(ApiCore.comunidadeContato).request(verb: Verb.get, pathParam: comuId),
    ComunidadeContatoModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) => _lista(
    DioProvider.of(ApiCore.comunidadeHumanogramaDto).request(verb: Verb.get, pathParam: comuId),
    ComunidadeHumanogramaModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeUsuarioModel>>> usuarios(int comuId) => _lista(
    DioProvider.of(ApiCore.comunidadeUsuarioVinculo).request(verb: Verb.get, pathParam: comuId),
    ComunidadeUsuarioModel.fromJson,
  );

  @override
  Future<Result<List<ComunidadeSolicitacaoModel>>> minhasSolicitacoes() => _lista(
    DioProvider.of(ApiCore.comunidadeSolicitacao).request(verb: Verb.get, pathParam: 'minhas'),
    ComunidadeSolicitacaoModel.fromJson,
  );

  @override
  Future<Result<ComunidadeSolicitacaoModel>> solicitar(int comuId, String? mensagem) async {
    try {
      final response = await DioProvider.of(ApiCore.comunidadeSolicitacao)
          .request(verb: Verb.post, body: {'comuId': comuId, 'csolMensagem': mensagem});
      switch (response) {
        case Ok(value: final value) when value is Map:
          return Result.ok(ComunidadeSolicitacaoModel.fromJson(Map<String, dynamic>.from(value)));
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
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
  Future<Result<void>> cancelarSolicitacao(int csolId) async {
    try {
      final response = await DioProvider.of(ApiCore.comunidadeSolicitacao)
          .request(verb: Verb.delete, pathParam: csolId);
      return switch (response) {
        Ok() => const Result.ok(null),
        Error(error: final error) => Result.error(error),
      };
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  @override
  Future<Result<void>> enviarMensagemLideranca(int chumId, String texto) async {
    try {
      final response = await DioProvider.of(ApiCore.comunidadeHumanogramaMensagem)
          .request(verb: Verb.post, body: {'chumId': chumId, 'mensTexto': texto});
      return switch (response) {
        Ok() => const Result.ok(null),
        Error(error: final error) => Result.error(error),
      };
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// GET que devolve uma lista de objetos, convertidos por [fromJson]. Item fora do formato devolve
  /// [kFormatoInvalido].
  Future<Result<List<T>>> _lista<T>(
    Future<Result<dynamic>> requisicao,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    try {
      final response = await requisicao;
      switch (response) {
        case Ok(value: final value) when value is List:
          return Result.ok(
            value
                .map((item) {
                  if (item is! Map) throw const FormatException(kFormatoInvalido);
                  return fromJson(Map<String, dynamic>.from(item));
                })
                .toList(growable: false),
          );
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } on FormatException {
      return Result.error(HandledException(message: kFormatoInvalido));
    } on TypeError {
      return Result.error(HandledException(message: kFormatoInvalido));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Resposta da API fora do formato esperado (chave já existente na API).
  static const kFormatoInvalido = 'formatoComunidadeInvalido';
}
