import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../comunidade_lista/repository/comunidade_lista_repository.dart';
import '../../comunidade_lista/use_case/comunidade_lista_usecase.dart';

/// Regras da tela "Comunidades que participo":
/// - as comunidades vêm de `/v1/comunidade/participo` (vínculo ativo do usuário logado), uma por comunidade, com o
///   primeiro endereço (se houver), ordenadas pelo nome sem diferenciar maiúsculas ([ComunidadeListaUseCase.ordenar]);
///   404 `registroNaoEncontrado` vira lista vazia;
/// - o detalhe de cada uma é o mesmo de "Encontrar comunidades" ([ComunidadeListaUseCase.detalhe]).
class ComunidadeParticipoUseCase {
  ComunidadeParticipoUseCase({required this.comunidadeListaRepository});

  final ComunidadeListaRepository comunidadeListaRepository;

  Future<Result<List<ComunidadeLocalModel>>> comunidades() async {
    final result = await comunidadeListaRepository.participo();
    return switch (result) {
      Ok(value: final lista) => Result.ok(ComunidadeListaUseCase.ordenar(lista)),
      Error(error: final error) when _semRegistros(error) => const Result.ok([]),
      Error() => result,
    };
  }

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == ComunidadeListaUseCase.kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == ComunidadeListaUseCase.kRegistroNaoEncontrado);
}
