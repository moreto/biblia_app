import 'package:app/config/usuario_session.dart';
import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/usuario/usuario_resumo_model.dart';
import '../../comunidade/use_case/comunidade_usecase.dart';
import '../../comunidade_lista/use_case/comunidade_lista_usecase.dart';
import '../repository/comunidade_humanograma_repository.dart';

/// Regras da aba "Liderança" (humanograma da comunidade selecionada):
/// - as comunidades selecionáveis são as do usuário, na ordem de "Minhas comunidades" (via [ComunidadeUseCase]);
///   a seleção ([selecionada]) mantém a atual se ela ainda existir, senão a primeira;
/// - a liderança vem de `/v1/comunidade-humanograma-dto/:comuId`, por cargo (sem cargo por último) e nome, como no
///   detalhe da comunidade ([ComunidadeListaUseCase.ordenarLideranca]); 404 `registroNaoEncontrado` vira lista vazia;
/// - os cargos vêm do catálogo `/v1/comunidade-humanograma-cargo` ([cargos], guardado depois da primeira consulta),
///   pela sequência (`chcaSeq`) e depois pelo nome; falha nos cargos não impede a lista (o formulário fica só com "sem cargo");
/// - a pessoa é um usuário do app, escolhido pela busca ([buscar], a partir de [buscaMinimo] caracteres, sem quem
///   já está na liderança) ou o próprio usuário logado ([eu], que a busca da API não traz);
/// - gravação ([salvar]): comunidade e usuário obrigatórios; o mesmo usuário não entra duas vezes na liderança da
///   comunidade (`liderancaDuplicada`; a API também responde 409); o cargo é opcional; sem `chumId` inclui, com
///   `chumId` altera; exclusão ([excluir]) pelo `chumId` (a API passa os subordinados ao superior de quem saiu);
/// - estrutura hierárquica: o superior (`comuParentId`) é outra pessoa da liderança da mesma comunidade, escolhida
///   em [superioresPara] (nem a própria pessoa nem quem está abaixo dela); senão `superiorInvalido`.
class ComunidadeHumanogramaUseCase {
  ComunidadeHumanogramaUseCase({
    required this.comunidadeHumanogramaRepository,
    required this.comunidadeUseCase,
    UsuarioResumoModel? Function()? usuarioLogado,
  }) : _usuarioLogado = usuarioLogado ?? _daSessao;

  final ComunidadeHumanogramaRepository comunidadeHumanogramaRepository;

  /// Comunidades do usuário logado (mesmas regras da aba "Minhas comunidades").
  final ComunidadeUseCase comunidadeUseCase;

  final UsuarioResumoModel? Function() _usuarioLogado;

  /// Mínimo de caracteres para buscar usuários.
  static const buscaMinimo = 2;

  static UsuarioResumoModel? _daSessao() {
    final detalhe = UsuarioSession.instance.usuarioDetalhe;
    if (detalhe == null) return null;
    return UsuarioResumoModel(usuaId: detalhe.usuaId, udetNome: detalhe.udetNome, udetUsuario: detalhe.udetUsuario);
  }

  /// O usuário logado, para "Eu mesmo"; nulo sem sessão.
  UsuarioResumoModel? get eu => _usuarioLogado();

  /// Usuários cujo nome ou nome de usuário contém [texto], sem os que já estão na [lideranca] (exceto [editando],
  /// a pessoa em alteração). Texto com menos de [buscaMinimo] caracteres devolve lista vazia sem chamar a API.
  Future<Result<List<UsuarioResumoModel>>> buscar(
    String texto,
    List<ComunidadeHumanogramaModel> lideranca, {
    ComunidadeHumanogramaModel? editando,
  }) async {
    final termo = texto.trim();
    if (termo.length < buscaMinimo) return const Result.ok([]);
    final result = await comunidadeHumanogramaRepository.buscarUsuarios(termo);
    switch (result) {
      case Ok(value: final lista):
        final ocupados = {
          for (final p in lideranca)
            if (p.chumId != editando?.chumId) p.usuaId,
        };
        return Result.ok(lista.where((u) => !ocupados.contains(u.usuaId)).toList(growable: false));
      case Error():
        return result;
    }
  }

  List<ComunidadeHumanogramaCargoModel>? _cargos;

  /// Comunidades que podem ser selecionadas na aba.
  Future<Result<List<ComunidadeResumo>>> comunidades() async {
    final result = await comunidadeUseCase.minhasComunidades();
    return switch (result) {
      Ok<MinhasComunidades>(value: final value) => Result.ok(value.comunidades),
      Error<MinhasComunidades>(error: final error) => Result.error(error),
    };
  }

  /// Comunidade selecionada: a de [comuId], se estiver na lista; senão a primeira. Nula se a lista está vazia.
  ComunidadeResumo? selecionada(List<ComunidadeResumo> comunidades, int? comuId) {
    for (final resumo in comunidades) {
      if (resumo.comunidade.comuId == comuId) return resumo;
    }
    return comunidades.firstOrNull;
  }

  Future<Result<List<ComunidadeHumanogramaModel>>> humanograma(int comuId) async {
    final result = await comunidadeHumanogramaRepository.humanograma(comuId);
    return switch (result) {
      Ok(value: final lista) => Result.ok(ComunidadeListaUseCase.ordenarLideranca(lista)),
      Error(error: final error) when _semRegistros(error) => const Result.ok([]),
      Error() => result,
    };
  }

  /// Cargos do catálogo, pela sequência e depois pelo nome ([ComunidadeListaUseCase.compararCargos]); depois da
  /// primeira consulta, do cache.
  Future<Result<List<ComunidadeHumanogramaCargoModel>>> cargos() async {
    final cache = _cargos;
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeHumanogramaRepository.cargos();
    switch (result) {
      case Ok(value: final lista):
        final ordenados = [...lista]
          ..sort((a, b) => ComunidadeListaUseCase.compararCargos(a.chcaSeq, a.chcaCargo, b.chcaSeq, b.chcaCargo));
        return Result.ok(_cargos = ordenados);
      case Error(error: final error) when _semRegistros(error):
        return Result.ok(_cargos = const []);
      case Error():
        return result;
    }
  }

  /// Chave de tradução do problema da [pessoa] a gravar, considerando a [lideranca] atual da comunidade; nula se
  /// ela pode ser gravada.
  static String? validar(ComunidadeHumanogramaModel pessoa, [List<ComunidadeHumanogramaModel> lideranca = const []]) {
    if (pessoa.comuId < 1) return 'comunidadeObrigatoria';
    if (pessoa.usuaId < 1) return 'selecioneUsuario';
    if (lideranca.any((p) => p.usuaId == pessoa.usuaId && p.chumId != pessoa.chumId)) return 'liderancaDuplicada';
    final superior = pessoa.comuParentId;
    if (superior != null && !superioresPara(pessoa, lideranca).any((n) => n.pessoa.chumId == superior)) {
      return 'superiorInvalido';
    }
    return null;
  }

  /// Quem pode ser superior da [pessoa] (nula = inclusão) na [lideranca], na ordem da estrutura hierárquica: todos
  /// da mesma comunidade, menos a própria pessoa e quem está abaixo dela.
  static List<LiderancaNo> superioresPara(
    ComunidadeHumanogramaModel? pessoa,
    List<ComunidadeHumanogramaModel> lideranca,
  ) {
    final chumId = pessoa?.chumId;
    final abaixo = ComunidadeListaUseCase.abaixoDe(lideranca, chumId);
    return [
      for (final n in ComunidadeListaUseCase.hierarquia(lideranca))
        if (n.pessoa.chumId != null &&
            n.pessoa.chumId != chumId &&
            !abaixo.contains(n.pessoa.chumId) &&
            (pessoa == null || n.pessoa.comuId == pessoa.comuId))
          n,
    ];
  }

  /// Inclui (sem `chumId`) ou altera a [pessoa], depois de [validar] com a [lideranca] atual.
  Future<Result<ComunidadeHumanogramaModel>> salvar(
    ComunidadeHumanogramaModel pessoa, [
    List<ComunidadeHumanogramaModel> lideranca = const [],
  ]) async {
    final erro = validar(pessoa, lideranca);
    if (erro != null) return Result.error(HandledException(message: erro));
    return pessoa.chumId == null
        ? comunidadeHumanogramaRepository.incluir(pessoa)
        : comunidadeHumanogramaRepository.alterar(pessoa);
  }

  Future<Result<void>> excluir(ComunidadeHumanogramaModel pessoa) async {
    final chumId = pessoa.chumId;
    if (chumId == null) return Result.error(HandledException(message: kRegistroNaoEncontrado));
    return comunidadeHumanogramaRepository.excluir(chumId);
  }

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
