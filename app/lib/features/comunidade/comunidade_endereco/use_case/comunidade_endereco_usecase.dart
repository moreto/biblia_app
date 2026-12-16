import 'package:commons/commons.dart';
import 'package:service/service.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../dashboard/widgets/musica/use_case/musica_usecase.dart' show AbrirUrl;
import '../../comunidade/use_case/comunidade_usecase.dart';
import '../repository/comunidade_endereco_repository.dart';

/// Regras da aba "Endereços" (endereços da comunidade selecionada):
/// - as comunidades selecionáveis são as do usuário, na ordem de "Minhas comunidades" (via [ComunidadeUseCase]);
///   a seleção ([selecionada]) mantém a atual se ela ainda existir, senão a primeira;
/// - os endereços da comunidade vêm de `/v1/comunidade-endereco/:comuId`, na ordem da API; 404
///   `registroNaoEncontrado` vira lista vazia;
/// - gravação ([salvar]): comunidade, CEP com 8 dígitos (gravado só com os dígitos), logradouro e município
///   obrigatórios ([validar]); número opcional, só com dígitos (`cend_numero` é inteiro no banco); tamanhos máximos
///   em [limites] (colunas de `biblia.comunidade_endereco`); textos sem espaços nas pontas e opcionais em branco
///   viram nulos; sem `cendId` inclui, com `cendId` altera; exclusão ([excluir]) pelo `cendId`;
/// - estados e municípios do formulário ficam em cache (municípios por estado);
/// - textos do card: [linhaPrincipal], [linhaLocal] e [cepFormatado];
/// - [uriMapa] (busca do endereço no mapa), aberto fora do app por [abrirMapa].
/// Tamanhos máximos dos campos do endereço.
typedef EnderecoLimites = ({int cep, int logradouro, int numero, int complemento, int bairro});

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

  /// Limites das colunas de `biblia.comunidade_endereco`; o número (`integer`) vai até 9 dígitos.
  static const EnderecoLimites limites = (cep: 8, logradouro: 256, numero: 9, complemento: 256, bairro: 60);

  /// Comunidades do usuário logado (mesmas regras da aba "Minhas comunidades").
  final ComunidadeUseCase comunidadeUseCase;

  List<EstadoModel>? _estados;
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

  Future<Result<List<EstadoModel>>> estados() async {
    final cache = _estados;
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeEnderecoRepository.estados();
    if (result case Ok(value: final value)) _estados = value;
    return result;
  }

  Future<Result<List<MunicipioModel>>> municipios(int estaId) async {
    final cache = _municipios[estaId];
    if (cache != null) return Result.ok(cache);
    final result = await comunidadeEnderecoRepository.municipios(estaId);
    if (result case Ok(value: final value)) _municipios[estaId] = value;
    return result;
  }

  /// Chave de tradução do primeiro problema do [endereco] a gravar; nula se ele pode ser gravado.
  String? validar(ComunidadeEnderecoModel endereco) {
    if (endereco.comuId < 1) return 'comunidadeObrigatoria';
    if (_digitos(endereco.cendCep).length != 8) return 'cepInvalido';
    if (endereco.cendLogradouro.trim().isEmpty) return 'logradouroObrigatorio';
    final numero = endereco.cendNumero?.trim() ?? '';
    if (numero.isNotEmpty && (numero.length > limites.numero || _digitos(numero) != numero)) return 'numeroInvalido';
    if (endereco.muniId < 1) return 'municipioObrigatorio';
    if (endereco.cendLogradouro.trim().length > limites.logradouro ||
        (endereco.cendComplemento?.trim().length ?? 0) > limites.complemento ||
        (endereco.cendBairro?.trim().length ?? 0) > limites.bairro) {
      return 'dadosInvalidos';
    }
    return null;
  }

  /// Inclui (sem `cendId`) ou altera o [endereco], depois de [validar].
  Future<Result<ComunidadeEnderecoModel>> salvar(ComunidadeEnderecoModel endereco) async {
    final erro = validar(endereco);
    if (erro != null) return Result.error(HandledException(message: erro));

    final registro = ComunidadeEnderecoModel(
      cendId: endereco.cendId,
      comuId: endereco.comuId,
      cendCep: _digitos(endereco.cendCep),
      cendLogradouro: endereco.cendLogradouro.trim(),
      cendNumero: _texto(endereco.cendNumero),
      cendComplemento: _texto(endereco.cendComplemento),
      cendBairro: _texto(endereco.cendBairro),
      muniId: endereco.muniId,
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

  /// "Bairro · Município - UF", só com o que houver; nula se nada.
  static String? linhaLocal(ComunidadeEnderecoModel endereco) {
    final municipio = [?_texto(endereco.muniNome), ?_texto(endereco.estaSigla)].join(' - ');
    final partes = [?_texto(endereco.cendBairro), if (municipio.isNotEmpty) municipio];
    return partes.isEmpty ? null : partes.join(' · ');
  }

  /// Busca do endereço no mapa (Google Maps; abre o app de mapas ou o navegador): "principal, bairro, município -
  /// UF, CEP, Brasil". Nulo se o endereço não tem logradouro.
  static Uri? uriMapa(ComunidadeEnderecoModel endereco) {
    if (_texto(endereco.cendLogradouro) == null) return null;
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': '${enderecoCompleto(endereco)}, Brasil'});
  }

  /// Endereço numa linha, para copiar e buscar no mapa: "principal, bairro, cidade - UF, CEP" (só o que houver).
  static String enderecoCompleto(ComunidadeEnderecoModel endereco) {
    final local = linhaLocal(endereco)?.replaceAll(' · ', ', ');
    final cep = _digitos(endereco.cendCep).isEmpty ? null : cepFormatado(endereco.cendCep);
    return [linhaPrincipal(endereco), ?local, ?cep].join(', ');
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

  static String? _texto(String? valor) {
    final texto = valor?.trim();
    return (texto?.isEmpty ?? true) ? null : texto;
  }

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
