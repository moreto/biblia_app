import 'package:commons/commons.dart';
import 'package:service/service.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../../data/model/comunidade/comunidade_solicitacao_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';
import '../../../dashboard/widgets/musica/use_case/musica_usecase.dart' show AbrirUrl;
import '../../comunidade_contato/use_case/comunidade_contato_usecase.dart';
import '../../comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import '../repository/comunidade_lista_repository.dart';

Future<bool> _abrirExterno(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// Detalhe de uma comunidade da lista. Cada parte é carregada em separado: nula se a consulta falhou (as outras
/// continuam valendo); lista vazia se não houver registros.
/// - [enderecos]: todos os endereços (ordem da API);
/// - [contatos]: registros de contato (campos preenchidos via [ComunidadeContatoUseCase.preenchidos]);
/// - [lideranca]: humanograma (pessoa e cargo), por cargo (sequência e nome) e nome da pessoa;
/// - [membrosAtivos]: só a quantidade de usuários ativos (a tela é aberta a qualquer usuário: não lista nomes).
typedef ComunidadeDetalhe = ({
  List<ComunidadeEnderecoModel>? enderecos,
  List<ComunidadeContatoModel>? contatos,
  List<ComunidadeHumanogramaModel>? lideranca,
  int? membrosAtivos,
});

/// Situação do usuário logado em relação a uma comunidade do detalhe ([ComunidadeListaUseCase.participacao]).
enum ParticipacaoSituacao {
  /// Criou a comunidade.
  criador,

  /// Tem vínculo ativo.
  membro,

  /// Tem pedido aguardando o criador (pode desistir).
  pendente,

  /// O último pedido foi recusado (pode pedir de novo).
  recusada,

  /// Pode pedir para entrar.
  livre,
}

/// Participação do usuário na comunidade; [csolId] é o pedido pendente (só em [ParticipacaoSituacao.pendente]).
typedef Participacao = ({ParticipacaoSituacao situacao, int? csolId});

/// Linhas de um endereço no detalhe da comunidade ([ComunidadeListaUseCase.linhasDoEndereco]).
typedef EnderecoLinhas = ({String principal, String? local, String? cep, String rotuloCep});

/// Pessoa da liderança na estrutura hierárquica ([ComunidadeListaUseCase.hierarquia]), com o que a ligação visual
/// entre os cards precisa:
/// - [nivel]: 0 é o topo;
/// - [ultimo]: é o último subordinado do seu superior (a linha vertical do nível termina nela);
/// - [temSubordinados]: tem alguém logo abaixo (a linha desce dela);
/// - [linhas]: para cada nível acima (1 até [nivel] - 1), se a linha vertical daquele nível continua ao lado dela
///   (o superior daquele nível ainda tem subordinados depois).
typedef LiderancaNo = ({
  ComunidadeHumanogramaModel pessoa,
  int nivel,
  bool ultimo,
  bool temSubordinados,
  List<bool> linhas,
});

/// Regras da tela "Encontrar comunidades" (todas as comunidades, de qualquer usuário, por país, estado e cidade):
/// - o país escolhe os estados ([estados]); o estado é obrigatório para buscar (`selecioneEstado`, sem chamar a
///   API); a cidade é opcional (sem ela, todas as cidades do estado); uma cidade de outro estado é ignorada;
/// - as comunidades vêm de `/v1/comunidade?estaId=&muniId=`, uma por comunidade, ordenadas pelo nome (sem
///   diferenciar maiúsculas); 404 `registroNaoEncontrado` vira lista vazia;
/// - países, estados e municípios ficam em cache (estados por país, municípios por estado);
/// - textos do card: [descricao] (tipo · denominação), [linhaEndereco] e [linhaLocal] (com o país, se não for o
///   Brasil);
/// - detalhe ([detalhe]): endereços, contatos, liderança e quantidade de membros ativos, carregados juntos; um
///   contato é aberto fora do app por [abrir] (discador, WhatsApp, e-mail ou navegador);
/// - pedido para entrar: [participacao] diz se o usuário criou, participa (vínculo ativo), tem pedido pendente, teve
///   o último recusado ou pode pedir; [solicitar] envia o pedido (mensagem opcional, sem espaços nas pontas, até
///   [kMensagemMax]; vazia vai nula) e [cancelar] desiste do pendente. Quem aprova é o criador da comunidade;
/// - liderança em estrutura hierárquica ([hierarquia]): cada pessoa abaixo do superior (`comuParentId`);
/// - mensagem à liderança: [podeEnviarMensagem] (não a si mesmo) e [enviarMensagemLideranca] (texto obrigatório,
///   sem espaços nas pontas, até [kMensagemLiderancaMax]); a pessoa recebe por e-mail e nas mensagens do app.
class ComunidadeListaUseCase {
  ComunidadeListaUseCase({required this.comunidadeListaRepository, AbrirUrl? abrirUrl, int? Function()? usuarioLogado})
    : _abrirUrl = abrirUrl ?? _abrirExterno,
      _usuarioLogado = usuarioLogado ?? (() => AuthSession.instance.userId);

  /// Id do usuário logado; injetável para testes.
  final int? Function() _usuarioLogado;

  /// Tamanho máximo da mensagem do pedido para entrar (`csol_mensagem`).
  static const kMensagemMax = 256;

  /// Tamanho máximo da mensagem a uma pessoa da liderança (limite da API).
  static const kMensagemLiderancaMax = 2000;

  final AbrirUrl _abrirUrl;

  final ComunidadeListaRepository comunidadeListaRepository;

  List<PaisModel>? _paises;
  final Map<int, List<EstadoModel>> _estados = {};
  final Map<int, List<MunicipioModel>> _municipios = {};

  /// Países, os preferidos primeiro (ordem da API).
  Future<Result<List<PaisModel>>> paises() async {
    final cache = _paises;
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeListaRepository.paises();
    if (result case Ok(value: final value)) _paises = value;
    return result;
  }

  /// Estados do país [paisId].
  Future<Result<List<EstadoModel>>> estados(int paisId) async {
    final cache = _estados[paisId];
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeListaRepository.estados(paisId);
    if (result case Ok(value: final value)) _estados[paisId] = value;
    return result;
  }

  Future<Result<List<MunicipioModel>>> municipios(int estaId) async {
    final cache = _municipios[estaId];
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeListaRepository.municipios(estaId);
    if (result case Ok(value: final value)) _municipios[estaId] = value;
    return result;
  }

  /// Comunidades do estado [estaId] e, se informada, da cidade [muniId]. Sem estado, `selecioneEstado`.
  /// [municipiosDoEstado] (quando conhecidos) descartam uma cidade que não é do estado.
  Future<Result<List<ComunidadeLocalModel>>> comunidades({
    int? estaId,
    int? muniId,
    List<MunicipioModel>? municipiosDoEstado,
  }) async {
    if (estaId == null || estaId < 1) return Result.error(HandledException(message: 'selecioneEstado'));
    final cidade = municipiosDoEstado == null || municipiosDoEstado.any((m) => m.muniId == muniId) ? muniId : null;

    final result = await comunidadeListaRepository.comunidades(estaId: estaId, muniId: cidade);
    switch (result) {
      case Ok<List<ComunidadeLocalModel>>(value: final lista):
        return Result.ok(ordenar(lista));
      case Error<List<ComunidadeLocalModel>>(error: final error):
        if (_semRegistros(error)) return const Result.ok([]);
        return result;
    }
  }

  static List<ComunidadeLocalModel> ordenar(List<ComunidadeLocalModel> lista) =>
      [...lista]..sort((a, b) => a.comuNome.trim().toLowerCase().compareTo(b.comuNome.trim().toLowerCase()));

  /// "Tipo · Denominação", só com o que houver; nula se nada.
  static String? descricao(ComunidadeLocalModel comunidade) {
    final partes = [?_texto(comunidade.ctipNome), ?_texto(comunidade.cdenNome)];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  /// "Logradouro, Número - Complemento", só com o que houver; nula sem logradouro.
  static String? linhaEndereco(ComunidadeLocalModel comunidade) {
    final logradouro = _texto(comunidade.cendLogradouro);
    if (logradouro == null) return null;
    final base = [logradouro, ?_texto(comunidade.cendNumero)].join(', ');
    final complemento = _texto(comunidade.cendComplemento);
    return complemento == null ? base : '$base - $complemento';
  }

  /// "Bairro · Município - UF", só com o que houver, e " · País" se não for do Brasil; nula se nada.
  static String? linhaLocal(ComunidadeLocalModel comunidade) => ComunidadeEnderecoUseCase.local(
    bairro: comunidade.cendBairro,
    municipio: comunidade.muniNome,
    estado: ComunidadeEnderecoUseCase.estadoExibicao(
      comunidade.paisIso2,
      sigla: comunidade.estaSigla,
      nome: comunidade.estaNome,
    ),
    paisIso2: comunidade.paisIso2,
    paisNome: comunidade.paisNome,
  );

  /// Detalhe da comunidade [comuId]: as quatro consultas em paralelo; cada uma que falhar fica nula (404
  /// `registroNaoEncontrado` vira vazio).
  Future<ComunidadeDetalhe> detalhe(int comuId) async {
    final (enderecos, contatos, lideranca, usuarios) = await (
      comunidadeListaRepository.enderecos(comuId),
      comunidadeListaRepository.contatos(comuId),
      comunidadeListaRepository.humanograma(comuId),
      comunidadeListaRepository.usuarios(comuId),
    ).wait;
    final pessoas = _valor(lideranca);
    final membros = _valor(usuarios);
    return (
      enderecos: _valor(enderecos),
      contatos: _valor(contatos)?.where((c) => ComunidadeContatoUseCase.preenchidos(c).isNotEmpty).toList(),
      lideranca: pessoas == null ? null : ordenarLideranca(pessoas),
      membrosAtivos: membros?.where((m) => m.cusuAtivo).length,
    );
  }

  /// Participação do usuário logado na [comunidade]: vínculos e pedidos consultados em paralelo (404 vira vazio).
  Future<Result<Participacao>> participacao(ComunidadeLocalModel comunidade) async {
    final eu = _usuarioLogado();
    if (eu == null) return Result.error(HandledException(message: 'headerInvalido'));
    if (comunidade.usuaId == eu) return const Result.ok((situacao: ParticipacaoSituacao.criador, csolId: null));

    final (usuarios, pedidos) = await (
      comunidadeListaRepository.usuarios(comunidade.comuId),
      comunidadeListaRepository.minhasSolicitacoes(),
    ).wait;
    final List<ComunidadeUsuarioModel> membros;
    switch (usuarios) {
      case Ok(value: final value):
        membros = value;
      case Error(error: final error):
        if (!_semRegistros(error)) return Result.error(error);
        membros = const [];
    }
    final List<ComunidadeSolicitacaoModel> minhas;
    switch (pedidos) {
      case Ok(value: final value):
        minhas = value;
      case Error(error: final error):
        if (!_semRegistros(error)) return Result.error(error);
        minhas = const [];
    }
    return Result.ok(situacaoDe(comuId: comunidade.comuId, eu: eu, membros: membros, pedidos: minhas));
  }

  /// Situação pelos [membros] da comunidade e pelos [pedidos] do usuário: vínculo ativo é membro; senão vale o
  /// pedido mais recente para a comunidade (pendente ou recusado); aprovado sem vínculo ativo (removido depois)
  /// ou sem pedido, livre.
  static Participacao situacaoDe({
    required int comuId,
    required int eu,
    required List<ComunidadeUsuarioModel> membros,
    required List<ComunidadeSolicitacaoModel> pedidos,
  }) {
    if (membros.any((m) => m.usuaId == eu && m.cusuAtivo)) {
      return (situacao: ParticipacaoSituacao.membro, csolId: null);
    }
    ComunidadeSolicitacaoModel? ultimo;
    for (final p in pedidos) {
      if (p.comuId == comuId && (ultimo == null || p.csolId > ultimo.csolId)) ultimo = p;
    }
    return switch (ultimo?.situacao) {
      SolicitacaoSituacao.pendente => (situacao: ParticipacaoSituacao.pendente, csolId: ultimo!.csolId),
      SolicitacaoSituacao.recusada => (situacao: ParticipacaoSituacao.recusada, csolId: null),
      _ => (situacao: ParticipacaoSituacao.livre, csolId: null),
    };
  }

  /// Chave de tradução do problema da [mensagem] do pedido; nula se ela pode ser enviada.
  static String? validarMensagem(String? mensagem) =>
      (mensagem?.trim().length ?? 0) > kMensagemMax ? 'mensagemMuitoLonga' : null;

  /// Pede para entrar na comunidade [comuId]; devolve a participação pendente com o id do pedido.
  Future<Result<Participacao>> solicitar(int comuId, String? mensagem) async {
    final erro = validarMensagem(mensagem);
    if (erro != null) return Result.error(HandledException(message: erro));
    final texto = mensagem?.trim();
    final result = await comunidadeListaRepository.solicitar(comuId, (texto?.isEmpty ?? true) ? null : texto);
    return switch (result) {
      Ok(value: final pedido) => Result.ok((situacao: ParticipacaoSituacao.pendente, csolId: pedido.csolId)),
      Error(error: final error) => Result.error(error),
    };
  }

  /// Desiste do pedido pendente [csolId]; devolve a participação livre.
  Future<Result<Participacao>> cancelar(int csolId) async {
    final result = await comunidadeListaRepository.cancelarSolicitacao(csolId);
    return switch (result) {
      Ok() => const Result.ok((situacao: ParticipacaoSituacao.livre, csolId: null)),
      Error(error: final error) => Result.error(error),
    };
  }

  /// Se o usuário logado pode escrever à [pessoa] da liderança: ela está gravada e não é ele mesmo.
  bool podeEnviarMensagem(ComunidadeHumanogramaModel pessoa) {
    final eu = _usuarioLogado();
    return pessoa.chumId != null && eu != null && pessoa.usuaId != eu;
  }

  /// Chave de tradução do problema da mensagem à liderança; nula se ela pode ser enviada.
  static String? validarMensagemLideranca(String? texto) {
    final mensagem = texto?.trim() ?? '';
    if (mensagem.isEmpty) return 'mensagemObrigatoria';
    if (mensagem.length > kMensagemLiderancaMax) return 'mensagemMuitoLonga';
    return null;
  }

  /// Envia o [texto] (sem espaços nas pontas) à [pessoa] da liderança, depois de [validarMensagemLideranca].
  Future<Result<void>> enviarMensagemLideranca(ComunidadeHumanogramaModel pessoa, String texto) async {
    final erro = validarMensagemLideranca(texto);
    if (erro != null) return Result.error(HandledException(message: erro));
    final chumId = pessoa.chumId;
    if (chumId == null) return Result.error(HandledException(message: 'registroNaoEncontrado'));
    return comunidadeListaRepository.enviarMensagemLideranca(chumId, texto.trim());
  }

  /// Ordem dos cargos: pela sequência (`chcaSeq`; sem sequência depois dos que têm) e depois pelo nome, sem
  /// diferenciar maiúsculas.
  static int compararCargos(int? seqA, String cargoA, int? seqB, String cargoB) {
    if ((seqA == null) != (seqB == null)) return seqA == null ? 1 : -1;
    if (seqA != null && seqB != null && seqA != seqB) return seqA.compareTo(seqB);
    return cargoA.trim().toLowerCase().compareTo(cargoB.trim().toLowerCase());
  }

  /// Liderança por cargo ([compararCargos]; sem cargo por último) e depois pelo nome, sem diferenciar maiúsculas.
  static List<ComunidadeHumanogramaModel> ordenarLideranca(List<ComunidadeHumanogramaModel> lista) {
    String chave(String? valor) => valor?.trim().toLowerCase() ?? '';
    return [...lista]..sort((a, b) {
      final cargoA = chave(a.chcaCargo);
      final cargoB = chave(b.chcaCargo);
      if (cargoA.isEmpty != cargoB.isEmpty) return cargoA.isEmpty ? 1 : -1;
      final porCargo = compararCargos(a.chcaSeq, cargoA, b.chcaSeq, cargoB);
      return porCargo != 0 ? porCargo : chave(a.nome).compareTo(chave(b.nome));
    });
  }

  /// Pessoas da [estrutura] (de [hierarquia]) que aparecem com as de [recolhidos] (`chumId`) recolhidas: os
  /// subordinados de quem está recolhido, em todos os níveis, saem da lista, e o recolhido fica sem
  /// [LiderancaNo.temSubordinados] (a linha para baixo some).
  static List<LiderancaNo> visiveis(List<LiderancaNo> estrutura, Set<int> recolhidos) {
    final resultado = <LiderancaNo>[];
    int? ocultarAbaixoDe;
    for (final no in estrutura) {
      if (ocultarAbaixoDe != null) {
        if (no.nivel > ocultarAbaixoDe) continue;
        ocultarAbaixoDe = null;
      }
      final recolhido = no.temSubordinados && recolhidos.contains(no.pessoa.chumId);
      if (!recolhido) {
        resultado.add(no);
        continue;
      }
      resultado.add((pessoa: no.pessoa, nivel: no.nivel, ultimo: no.ultimo, temSubordinados: false, linhas: no.linhas));
      ocultarAbaixoDe = no.nivel;
    }
    return resultado;
  }

  /// Quantidade de subordinados diretos (um nível abaixo) de cada pessoa da [estrutura], por `chumId`; quem não tem
  /// subordinados não aparece.
  static Map<int, int> subordinadosDiretos(List<LiderancaNo> estrutura) {
    final contagem = <int, int>{};
    for (final (i, no) in estrutura.indexed) {
      final chumId = no.pessoa.chumId;
      if (chumId == null || !no.temSubordinados) continue;
      var total = 0;
      for (final abaixo in estrutura.skip(i + 1)) {
        if (abaixo.nivel <= no.nivel) break;
        if (abaixo.nivel == no.nivel + 1) total++;
      }
      contagem[chumId] = total;
    }
    return contagem;
  }

  /// Estrutura hierárquica da liderança: cada pessoa vem logo depois do superior (`comuParentId` = `chumId` dele),
  /// com [LiderancaNo.nivel] um acima; no topo (nível 0) ficam quem não tem superior ou tem um superior fora da
  /// [lista]. Pessoas do mesmo nível seguem [ordenarLideranca]. Um ciclo (dado inválido) não trava: a pessoa já
  /// mostrada não se repete e o restante do ciclo vai para o topo.
  static List<LiderancaNo> hierarquia(List<ComunidadeHumanogramaModel> lista) {
    final ordenada = ordenarLideranca(lista);
    final ids = {for (final p in ordenada) p.chumId};
    final abaixo = <int, List<ComunidadeHumanogramaModel>>{};
    final topo = <ComunidadeHumanogramaModel>[];
    for (final p in ordenada) {
      final superior = p.comuParentId;
      if (superior != null && superior != p.chumId && ids.contains(superior)) {
        (abaixo[superior] ??= []).add(p);
      } else {
        topo.add(p);
      }
    }

    final resultado = <LiderancaNo>[];
    final vistos = Set<ComunidadeHumanogramaModel>.identity();
    void incluir(ComunidadeHumanogramaModel p, int nivel, {required bool ultimo, required List<bool> linhas}) {
      if (!vistos.add(p)) return;
      final subordinados = [
        for (final f in abaixo[p.chumId] ?? const <ComunidadeHumanogramaModel>[])
          if (!vistos.contains(f)) f,
      ];
      resultado.add((
        pessoa: p,
        nivel: nivel,
        ultimo: ultimo,
        temSubordinados: subordinados.isNotEmpty,
        linhas: List.unmodifiable(linhas),
      ));
      // Linhas dos subordinados: as minhas e, se não estou no topo, a do meu nível (continua se não sou o último).
      final linhasAbaixo = nivel == 0 ? const <bool>[] : [...linhas, !ultimo];
      for (var i = 0; i < subordinados.length; i++) {
        incluir(subordinados[i], nivel + 1, ultimo: i == subordinados.length - 1, linhas: linhasAbaixo);
      }
    }

    for (var i = 0; i < topo.length; i++) {
      incluir(topo[i], 0, ultimo: i == topo.length - 1, linhas: const []);
    }
    for (final p in ordenada) {
      incluir(p, 0, ultimo: true, linhas: const []); // só sobra quem está num ciclo
    }
    return resultado;
  }

  /// `chumId` de todos que estão abaixo de [chumId] na hierarquia da [lista] (subordinados diretos e indiretos).
  static Set<int> abaixoDe(List<ComunidadeHumanogramaModel> lista, int? chumId) {
    final resultado = <int>{};
    if (chumId == null) return resultado;
    var nivel = {chumId};
    while (nivel.isNotEmpty) {
      final proximo = <int>{};
      for (final p in lista) {
        final id = p.chumId;
        if (id != null && nivel.contains(p.comuParentId) && resultado.add(id)) proximo.add(id);
      }
      nivel = proximo;
    }
    return resultado;
  }

  /// Abre o contato fora do app; `naoFoiPossivelAbrirLink` se não der.
  Future<Result<void>> abrir(ContatoCampo campo, String valor) async {
    final destino = ComunidadeContatoUseCase.uri(campo, valor);
    try {
      if (destino != null && await _abrirUrl(destino)) return const Result.ok(null);
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    return Result.error(HandledException(message: 'naoFoiPossivelAbrirLink'));
  }

  /// Abre um endereço do detalhe no mapa; `naoFoiPossivelAbrirLink` se não der.
  Future<Result<void>> abrirMapa(ComunidadeEnderecoModel endereco) =>
      ComunidadeEnderecoUseCase.abrirUri(_abrirUrl, ComunidadeEnderecoUseCase.uriMapa(endereco));

  /// Linhas de um endereço do detalhe: principal, local (bairro · cidade - UF, e o país fora do Brasil), CEP
  /// formatado ou código postal (nulo se não houver) e a chave do rótulo dele (`cep` ou `codigoPostal`).
  static EnderecoLinhas linhasDoEndereco(ComunidadeEnderecoModel endereco) => (
    principal: ComunidadeEnderecoUseCase.linhaPrincipal(endereco),
    local: ComunidadeEnderecoUseCase.linhaLocal(endereco),
    cep: ComunidadeEnderecoUseCase.cepExibicao(endereco),
    rotuloCep: ComunidadeEnderecoUseCase.rotuloCep(endereco.paisIso2),
  );

  /// Valor de uma consulta: a lista, vazia no 404, nula em outro erro (registrado no log).
  static List<T>? _valor<T>(Result<List<T>> result) {
    switch (result) {
      case Ok<List<T>>(value: final value):
        return value;
      case Error<List<T>>(error: final error):
        if (_semRegistros(error)) return const [];
        Log.print(error.toString(), name: kApp, title: 'Erro');
        return null;
    }
  }

  /// Chave de tradução da mensagem de um erro.
  static String mensagemErro(Exception error) => switch (error) {
    HandledException(message: final message) => message,
    HttpServiceException(message: final message?) => message,
    _ => kDefaultAppError,
  };

  static String? _texto(String? valor) {
    final texto = valor?.trim();
    return (texto?.isEmpty ?? true) ? null : texto;
  }

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
