import 'package:commons/commons.dart';
import 'package:service/service.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';
import '../../../dashboard/widgets/musica/use_case/musica_usecase.dart' show AbrirUrl;
import '../../comunidade/use_case/comunidade_usecase.dart';
import '../repository/comunidade_endereco_repository.dart';

/// Regras da aba "Endereços" (endereços da comunidade selecionada):
/// - as comunidades selecionáveis são as do usuário, na ordem de "Minhas comunidades" (via [ComunidadeUseCase]);
///   a seleção ([selecionada]) mantém a atual se ela ainda existir, senão a primeira;
/// - os endereços da comunidade vêm de `/v1/comunidade-endereco/:comuId`, na ordem da API; 404
///   `registroNaoEncontrado` vira lista vazia;
/// - gravação ([salvar]), no padrão internacional (UPU S42 / ISO 19160): comunidade, logradouro e cidade
///   obrigatórios ([validar]); a cidade é a da lista (`muniId`) ou digitada (`cendCidade`, quando não está na lista,
///   com o estado da lista ou digitado). O código postal depende do país do endereço ([doBrasil]): no Brasil, CEP
///   obrigatório com 8 dígitos (gravado só com os dígitos); nos demais, no formato do país ([PaisModel.cepRegex]; sem
///   formato, letras, dígitos, espaço e hífen), até [EnderecoLimites.codigoPostal], obrigatório se
///   [PaisModel.cepObrigatorio] (gravado em maiúsculas). Número opcional, em texto ("123-A", "S/N"); tamanhos máximos
///   em [limites] (colunas de `biblia.comunidade_endereco`); textos sem espaços nas pontas e opcionais em branco viram
///   nulos; sem `cendId` inclui, com `cendId` altera; exclusão ([excluir]) pelo `cendId`;
/// - países, estados e municípios do formulário ficam em cache (estados por país, municípios por estado); o país vem
///   antes do estado;
/// - textos do card: [linhaPrincipal], [linhaLocal] (com o país, se não for o Brasil; fora do Brasil, o estado pelo
///   nome: [estadoExibicao]), [cepExibicao] e [rotuloCep]; nas listas, [rotuloEstado];
/// - [uriMapa] (as coordenadas do endereço, se houver; senão a busca do endereço, com o país), aberto fora do app
///   por [abrirMapa].
/// Tamanhos máximos dos campos do endereço.
typedef EnderecoLimites = ({
  int cep,
  int codigoPostal,
  int logradouro,
  int numero,
  int complemento,
  int bairro,
  int cidade,
  int estado,
});

class ComunidadeEnderecoUseCase {
  ComunidadeEnderecoUseCase({
    required this.comunidadeEnderecoRepository,
    required this.comunidadeUseCase,
    AbrirUrl? abrirUrl,
  }) : _abrirUrl = abrirUrl ?? abrirExterno;

  final AbrirUrl _abrirUrl;

  /// Abre fora do app (mapa, discador, e-mail, navegador).
  static Future<bool> abrirExterno(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

  final ComunidadeEnderecoRepository comunidadeEnderecoRepository;

  /// Limites das colunas de `biblia.comunidade_endereco`: CEP do Brasil com 8 dígitos e código postal de outro país
  /// até 12 (`cend_cep`).
  static const EnderecoLimites limites = (
    cep: 8,
    codigoPostal: 12,
    logradouro: 256,
    numero: 20,
    complemento: 256,
    bairro: 100,
    cidade: 150,
    estado: 100,
  );

  /// Comunidades do usuário logado (mesmas regras da aba "Minhas comunidades").
  final ComunidadeUseCase comunidadeUseCase;

  List<PaisModel>? _paises;
  final Map<int, List<EstadoModel>> _estados = {};
  final Map<int, List<MunicipioModel>> _municipios = {};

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

  Future<Result<List<ComunidadeEnderecoModel>>> enderecos(int comuId) async {
    final result = await comunidadeEnderecoRepository.enderecos(comuId);
    if (result case Error(error: final error) when _semRegistros(error)) return const Result.ok([]);
    return result;
  }

  /// Países, os preferidos primeiro (ordem da API).
  Future<Result<List<PaisModel>>> paises() async {
    final cache = _paises;
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeEnderecoRepository.paises();
    if (result case Ok(value: final value)) _paises = value;
    return result;
  }

  /// Estados do país [paisId].
  Future<Result<List<EstadoModel>>> estados(int paisId) async {
    final cache = _estados[paisId];
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeEnderecoRepository.estados(paisId);
    if (result case Ok(value: final value)) _estados[paisId] = value;
    return result;
  }

  Future<Result<List<MunicipioModel>>> municipios(int estaId) async {
    final cache = _municipios[estaId];
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeEnderecoRepository.municipios(estaId);
    if (result case Ok(value: final value)) _municipios[estaId] = value;
    return result;
  }

  /// País [paisId] da lista em cache ([paises]); nulo se ela ainda não foi carregada ou não tem o país.
  PaisModel? _pais(int? paisId) => _paises?.where((p) => p.paisId == paisId).firstOrNull;

  /// Chave de tradução do primeiro problema do [endereco] a gravar; nula se ele pode ser gravado. O formato do código
  /// postal é o do país do endereço (da lista de [paises]).
  String? validar(ComunidadeEnderecoModel endereco) {
    if (endereco.comuId < 1) return 'comunidadeObrigatoria';
    final pais = _pais(endereco.paisId);
    if (doBrasil(endereco.paisIso2)) {
      if (_digitos(endereco.cendCep).length != limites.cep) return 'cepInvalido';
    } else {
      final codigo = endereco.cendCep.trim();
      if (codigo.isEmpty) {
        if (pais?.cepObrigatorio ?? false) return 'codigoPostalObrigatorio';
      } else if (codigo.length > limites.codigoPostal || !codigoPostalValido(codigo, pais?.cepRegex)) {
        return 'codigoPostalInvalido';
      }
    }
    if (endereco.cendLogradouro.trim().isEmpty) return 'logradouroObrigatorio';
    if ((endereco.cendNumero?.trim().length ?? 0) > limites.numero) return 'numeroInvalido';
    if (!_cidadeDaLista(endereco) && _texto(endereco.cendCidade) == null) return 'municipioObrigatorio';
    if (endereco.cendLogradouro.trim().length > limites.logradouro ||
        (endereco.cendComplemento?.trim().length ?? 0) > limites.complemento ||
        (endereco.cendBairro?.trim().length ?? 0) > limites.bairro ||
        (endereco.cendCidade?.trim().length ?? 0) > limites.cidade ||
        (endereco.cendEstado?.trim().length ?? 0) > limites.estado) {
      return 'dadosInvalidos';
    }
    return null;
  }

  /// O código postal [codigo] (não vazio) segue o formato [regex] do país (texto inteiro, sem diferenciar
  /// maiúsculas); sem formato (ou formato inválido), letras, dígitos, espaço e hífen.
  static bool codigoPostalValido(String codigo, String? regex) {
    if (regex != null && regex.isNotEmpty) {
      try {
        return RegExp('^(?:$regex)\$', caseSensitive: false).hasMatch(codigo);
      } on FormatException {
        // formato que o Dart não entende: vale a regra geral
      }
    }
    return _codigoPostal.hasMatch(codigo);
  }

  static bool _cidadeDaLista(ComunidadeEnderecoModel endereco) => (endereco.muniId ?? 0) > 0;

  /// Inclui (sem `cendId`) ou altera o [endereco], depois de [validar]. Com a cidade da lista, cidade e estado
  /// digitados são descartados; com o estado da lista, o estado digitado.
  Future<Result<ComunidadeEnderecoModel>> salvar(ComunidadeEnderecoModel endereco) async {
    final erro = validar(endereco);
    if (erro != null) return Result.error(HandledException(message: erro));

    final daLista = _cidadeDaLista(endereco);
    final registro = ComunidadeEnderecoModel(
      cendId: endereco.cendId,
      comuId: endereco.comuId,
      cendCep: doBrasil(endereco.paisIso2) ? _digitos(endereco.cendCep) : endereco.cendCep.trim().toUpperCase(),
      cendLogradouro: endereco.cendLogradouro.trim(),
      cendNumero: _texto(endereco.cendNumero),
      cendComplemento: _texto(endereco.cendComplemento),
      cendBairro: _texto(endereco.cendBairro),
      muniId: daLista ? endereco.muniId : null,
      cendCidade: daLista ? null : _texto(endereco.cendCidade),
      estaId: endereco.estaId,
      cendEstado: daLista || endereco.estaId != null ? null : _texto(endereco.cendEstado),
      paisId: endereco.paisId,
      paisIso2: endereco.paisIso2,
      cendLatitude: endereco.cendLatitude,
      cendLongitude: endereco.cendLongitude,
    );
    return registro.cendId == null
        ? comunidadeEnderecoRepository.incluir(registro)
        : comunidadeEnderecoRepository.alterar(registro);
  }

  Future<Result<void>> excluir(ComunidadeEnderecoModel endereco) async {
    final cendId = endereco.cendId;
    if (cendId == null) return Result.error(HandledException(message: 'registroNaoEncontrado'));
    return comunidadeEnderecoRepository.excluir(cendId);
  }

  /// "Logradouro, Número - Complemento", só com o que houver.
  static String linhaPrincipal(ComunidadeEnderecoModel endereco) {
    final numero = _texto(endereco.cendNumero);
    final complemento = _texto(endereco.cendComplemento);
    final base = [endereco.cendLogradouro.trim(), ?numero].join(', ');
    return complemento == null ? base : '$base - $complemento';
  }

  /// "Bairro · Município - UF", só com o que houver, e " · País" se o endereço não for do Brasil; nula se nada.
  static String? linhaLocal(ComunidadeEnderecoModel endereco) => local(
    bairro: endereco.cendBairro,
    municipio: endereco.muniNome ?? endereco.cendCidade,
    estado: estadoExibicao(
      endereco.paisIso2,
      sigla: endereco.estaSigla,
      nome: endereco.estaNome ?? endereco.cendEstado,
    ),
    paisIso2: endereco.paisIso2,
    paisNome: endereco.paisNome,
  );

  /// "Bairro · Município - UF · País" (o país só fora do Brasil), só com o que houver; nula se nada.
  static String? local({String? bairro, String? municipio, String? estado, String? paisIso2, String? paisNome}) {
    final cidade = [?_texto(municipio), ?_texto(estado)].join(' - ');
    final pais = doBrasil(paisIso2) ? null : _texto(paisNome);
    final partes = [?_texto(bairro), if (cidade.isNotEmpty) cidade, ?pais];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  /// Estado para exibir: a UF no Brasil (o nome, se o estado foi digitado); nos demais países o nome (a sigla é um
  /// código do GeoNames, como "55").
  static String? estadoExibicao(String? paisIso2, {String? sigla, String? nome}) =>
      doBrasil(paisIso2) ? (_texto(sigla) ?? _texto(nome)) : (_texto(nome) ?? _texto(sigla));

  /// Rótulo do estado numa lista: "UF · Nome" no Brasil; só o nome nos demais países.
  static String rotuloEstado(EstadoModel estado, {required bool brasil}) =>
      brasil ? '${estado.estaSigla} · ${estado.estaNome}' : estado.estaNome;

  /// O país do endereço é o Brasil: `BR` ou desconhecido (endereços anteriores à escolha do país).
  static bool doBrasil(String? paisIso2) => paisIso2 == null || paisIso2 == PaisModel.kBrasilIso2;

  /// Chave de tradução do rótulo do CEP: `cep` no Brasil, `codigoPostal` nos demais países.
  static String rotuloCep(String? paisIso2) => doBrasil(paisIso2) ? 'cep' : 'codigoPostal';

  /// CEP para exibir: no Brasil, [cepFormatado]; nos demais países, o código postal como gravado. Nulo se vazio.
  static String? cepExibicao(ComunidadeEnderecoModel endereco) {
    final cep = _texto(endereco.cendCep);
    if (cep == null) return null;
    return doBrasil(endereco.paisIso2) ? cepFormatado(cep) : cep;
  }

  /// Endereço no mapa (Google Maps; abre o app de mapas ou o navegador): as coordenadas, se houver; senão a busca
  /// "principal, bairro, município - UF, CEP, país" (no Brasil, o nome do país vem no fim; nos demais, já está na
  /// linha do local). Nulo se o endereço não tem coordenadas nem logradouro.
  static Uri? uriMapa(ComunidadeEnderecoModel endereco) {
    final (latitude, longitude) = (endereco.cendLatitude, endereco.cendLongitude);
    if (latitude != null && longitude != null) {
      return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '$latitude,$longitude'});
    }
    if (_texto(endereco.cendLogradouro) == null) return null;
    final pais = doBrasil(endereco.paisIso2) ? (_texto(endereco.paisNome) ?? 'Brasil') : null;
    final busca = [enderecoCompleto(endereco), ?pais].join(', ');
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': busca});
  }

  /// Endereço numa linha, para copiar e buscar no mapa: "principal, bairro, cidade - UF, país, CEP" (só o que
  /// houver; o país só fora do Brasil).
  static String enderecoCompleto(ComunidadeEnderecoModel endereco) {
    final local = linhaLocal(endereco)?.replaceAll(' · ', ', ');
    return [linhaPrincipal(endereco), ?local, ?cepExibicao(endereco)].join(', ');
  }

  /// Abre o endereço no mapa; `naoFoiPossivelAbrirLink` se não der.
  Future<Result<void>> abrirMapa(ComunidadeEnderecoModel endereco) => abrirUri(_abrirUrl, uriMapa(endereco));

  /// Abre [destino] com [abrir]; `naoFoiPossivelAbrirLink` se for nulo, falhar ou não abrir.
  static Future<Result<void>> abrirUri(AbrirUrl abrir, Uri? destino) async {
    try {
      if (destino != null && await abrir(destino)) return const Result.ok(null);
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    return Result.error(HandledException(message: 'naoFoiPossivelAbrirLink'));
  }

  /// CEP como "00000-000" quando tem 8 dígitos; senão como veio.
  static String cepFormatado(String cep) {
    final digitos = _digitos(cep);
    return digitos.length == 8 ? '${digitos.substring(0, 5)}-${digitos.substring(5)}' : cep.trim();
  }

  static String _digitos(String valor) => valor.replaceAll(RegExp(r'\D'), '');

  /// Código postal de outro país: letras, dígitos, espaço e hífen (vazio é aceito: é opcional).
  static final _codigoPostal = RegExp(r'^[A-Za-z0-9 -]*$');

  static String? _texto(String? valor) {
    final texto = valor?.trim();
    return (texto?.isEmpty ?? true) ? null : texto;
  }

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
