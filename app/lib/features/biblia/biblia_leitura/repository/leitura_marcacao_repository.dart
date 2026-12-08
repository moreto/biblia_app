import 'package:commons/commons.dart';
import 'package:service/service.dart';

/// Marca-texto e anotações de um capítulo como a API guarda: listas JSON no mesmo formato do aparelho
/// (`MarcaTextoArmazenamentoLocal.codificar` e `AnotacaoArmazenamentoLocal.codificar`).
typedef MarcacaoCapituloRemota = ({
  int versaId,
  int livrId,
  int capiNumero,
  List<dynamic> marcaTexto,
  List<dynamic> anotacoes,
});

/// Marcações da leitura do usuário logado na API (`/v1/leitura-marcacao` e `/v1/leitura-tag`).
abstract interface class LeituraMarcacaoRepository {
  /// Todas as marcações do usuário, uma por capítulo.
  Future<Result<List<MarcacaoCapituloRemota>>> todas();

  /// Grava as duas listas do capítulo (vazias apagam o capítulo na API).
  Future<Result<void>> salvarCapitulo(MarcacaoCapituloRemota marcacao);

  /// Tags do usuário (lista vazia se ele nunca gravou).
  Future<Result<List<dynamic>>> tags();

  /// Substitui as tags do usuário.
  Future<Result<void>> salvarTags(List<dynamic> tags);
}

/// [LeituraMarcacaoRepository] pelo `DioProvider`.
class LeituraMarcacaoRepositoryImpl implements LeituraMarcacaoRepository {
  @override
  Future<Result<List<MarcacaoCapituloRemota>>> todas() async {
    final result = await _request(ApiCore.leituraMarcacao, Verb.get);
    return switch (result) {
      Ok(value: final List<dynamic> lista) => Result.ok([
        for (final item in lista)
          if (item case {
            'versaId': final int versaId,
            'livrId': final int livrId,
            'capiNumero': final int capiNumero,
            'lmarMarcaTexto': final List<dynamic> marcaTexto,
            'lmarAnotacao': final List<dynamic> anotacoes,
          })
            (versaId: versaId, livrId: livrId, capiNumero: capiNumero, marcaTexto: marcaTexto, anotacoes: anotacoes),
      ]),
      Ok() => Result.error(HandledException(message: 'respostaApiInvalida')),
      Error(error: final error) => Result.error(error),
    };
  }

  @override
  Future<Result<void>> salvarCapitulo(MarcacaoCapituloRemota marcacao) async {
    final result = await _request(
      ApiCore.leituraMarcacao,
      Verb.put,
      body: {
        'versaId': marcacao.versaId,
        'livrId': marcacao.livrId,
        'capiNumero': marcacao.capiNumero,
        'lmarMarcaTexto': marcacao.marcaTexto,
        'lmarAnotacao': marcacao.anotacoes,
      },
    );
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(error: final error) => Result.error(error),
    };
  }

  @override
  Future<Result<List<dynamic>>> tags() async {
    final result = await _request(ApiCore.leituraTag, Verb.get);
    return switch (result) {
      Ok(value: {'ltagTags': final List<dynamic> tags}) => Result.ok(tags),
      Ok() => Result.error(HandledException(message: 'respostaApiInvalida')),
      Error(error: final error) => Result.error(error),
    };
  }

  @override
  Future<Result<void>> salvarTags(List<dynamic> tags) async {
    final result = await _request(ApiCore.leituraTag, Verb.put, body: {'ltagTags': tags});
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(error: final error) => Result.error(error),
    };
  }

  Future<Result<dynamic>> _request(ApiCore api, Verb verb, {Map<String, dynamic>? body}) async {
    try {
      return await DioProvider.of(api).request(verb: verb, body: body);
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
