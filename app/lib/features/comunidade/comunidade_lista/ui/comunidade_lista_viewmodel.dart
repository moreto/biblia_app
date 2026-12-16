import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../../data/model/localidade/estado_model.dart';
import '../../../../data/model/localidade/municipio_model.dart';
import '../../../../data/model/localidade/pais_model.dart';
import '../../comunidade_contato/use_case/comunidade_contato_usecase.dart';
import '../../comunidade_endereco/use_case/comunidade_endereco_usecase.dart';
import '../use_case/comunidade_lista_usecase.dart';

/// Estado da tela "Encontrar comunidades": filtro por país, estado e cidade e as comunidades encontradas.
///
/// - Ao criar, [estadosCommand] carrega os países (uma vez; o selecionado começa no primeiro da lista, os
///   preferidos vêm no topo, ex.: Brasil) e os estados do país selecionado (com [carregarEstados] falso, não: a
///   tela "Comunidades que participo" usa este viewmodel só para o detalhe).
/// - [selecionarPais] guarda o país, limpa estado, cidade e comunidades e carrega os estados dele.
/// - [selecionarEstado] guarda o estado, limpa a cidade, carrega os municípios dele e busca as comunidades;
///   [selecionarCidade] (nula = todas as cidades) busca de novo. Se o filtro mudar durante uma busca, ela é
///   refeita com o filtro novo (só o resultado do filtro atual é mostrado).
/// - [buscarCommand] busca com o filtro atual (atualizar); [comunidades] é nula até a primeira busca.
/// - Detalhe (dialog ao tocar numa comunidade): [detalheCommand] carrega endereços, contatos, liderança e membros
///   ativos da comunidade ([detalhe]); [acessarCommand] abre um contato fora do app.
/// - Pedido para entrar (no detalhe): [participacaoCommand] carrega a situação do usuário ([participacao]);
///   [solicitarCommand] pede para entrar e [cancelarCommand] desiste; os dois atualizam [participacao].
/// - Mensagem à liderança (no detalhe): [mensagemLiderancaCommand] envia o texto à pessoa, se
///   [podeEnviarMensagem] (não a si mesmo).
class ComunidadeListaViewmodel extends ChangeNotifier {
  ComunidadeListaViewmodel({required this.comunidadeListaUseCase, bool carregarEstados = true}) {
    if (carregarEstados) estadosCommand.execute();
  }

  final ComunidadeListaUseCase comunidadeListaUseCase;

  late final Command0<void> estadosCommand = Command0(_carregarEstados);
  late final Command0<void> buscarCommand = Command0(_buscar);
  late final Command1<ComunidadeDetalhe, int> detalheCommand = Command1(_detalhe);

  /// Abre um endereço do detalhe no mapa, fora do app.
  late final Command1<void, ComunidadeEnderecoModel> mapaCommand = Command1(comunidadeListaUseCase.abrirMapa);

  late final Command1<void, (ContatoCampo, String)> acessarCommand = Command1(
    (item) => comunidadeListaUseCase.abrir(item.$1, item.$2),
  );

  late final Command1<void, ComunidadeLocalModel> participacaoCommand = Command1(_carregarParticipacao);

  /// Pede para entrar na comunidade (comuId, mensagem opcional).
  late final Command1<void, (int, String?)> solicitarCommand = Command1(
    (item) => _atualizarParticipacao(item.$1, comunidadeListaUseCase.solicitar(item.$1, item.$2)),
  );

  /// Desiste do pedido pendente (comuId, csolId).
  late final Command1<void, (int, int)> cancelarCommand = Command1(
    (item) => _atualizarParticipacao(item.$1, comunidadeListaUseCase.cancelar(item.$2)),
  );

  /// Envia a mensagem (pessoa da liderança, texto); o resultado vira SnackBar no detalhe.
  late final Command1<void, (ComunidadeHumanogramaModel, String)> mensagemLiderancaCommand = Command1(
    (item) => comunidadeListaUseCase.enviarMensagemLideranca(item.$1, item.$2),
  );

  bool podeEnviarMensagem(ComunidadeHumanogramaModel pessoa) => comunidadeListaUseCase.podeEnviarMensagem(pessoa);
  String? validarMensagemLideranca(String? texto) => ComunidadeListaUseCase.validarMensagemLideranca(texto);
  int get mensagemLiderancaMax => ComunidadeListaUseCase.kMensagemLiderancaMax;

  int? _participacaoDe;
  Participacao? _participacao;

  /// Situação do usuário na comunidade [participacaoDe]; nula enquanto carrega ou se falhou.
  Participacao? get participacao => _participacao;
  int? get participacaoDe => _participacaoDe;

  /// Pedido, desistência ou carregamento da participação em andamento.
  bool get participacaoOcupada => participacaoCommand.running || solicitarCommand.running || cancelarCommand.running;

  String? validarMensagem(String? mensagem) => ComunidadeListaUseCase.validarMensagem(mensagem);
  int get mensagemMax => ComunidadeListaUseCase.kMensagemMax;

  int? _detalheDe;
  ComunidadeDetalhe? _detalheCarregado;

  /// Detalhe carregado da comunidade [detalheDe]; nulo enquanto carrega.
  ComunidadeDetalhe? get detalhe => _detalheCarregado;
  int? get detalheDe => _detalheDe;

  List<PaisModel>? _paises;

  /// Países do filtro; nula até carregar.
  List<PaisModel>? get paises => _paises;

  int? _paisId;

  /// País selecionado; nulo até os países carregarem.
  int? get paisId => _paisId;

  /// O país selecionado é o Brasil (ou ainda não há país): os estados aparecem como "UF · Nome".
  bool get paisBrasil =>
      ComunidadeEnderecoUseCase.doBrasil(_paises?.where((p) => p.paisId == _paisId).firstOrNull?.paisIso2);

  /// Rótulo do estado no filtro: "UF · Nome" no Brasil; só o nome nos demais países.
  String rotuloEstado(EstadoModel estado) => ComunidadeEnderecoUseCase.rotuloEstado(estado, brasil: paisBrasil);

  List<EstadoModel>? _estados;

  /// Estados do país selecionado; nula até carregar.
  List<EstadoModel>? get estados => _estados;

  List<MunicipioModel>? _municipios;

  /// Municípios do estado selecionado; nula sem estado ou enquanto carrega.
  List<MunicipioModel>? get municipios => _municipios;

  bool _carregandoMunicipios = false;
  bool get carregandoMunicipios => _carregandoMunicipios;

  int? _estaId;
  int? get estaId => _estaId;

  int? _muniId;

  /// Cidade selecionada; nula = todas as cidades do estado.
  int? get muniId => _muniId;

  List<ComunidadeLocalModel>? _comunidades;

  /// Comunidades do filtro; nula antes da primeira busca.
  List<ComunidadeLocalModel>? get comunidades => _comunidades;

  bool get ocupado => estadosCommand.running || buscarCommand.running || _carregandoMunicipios;

  /// Seleciona o país: limpa estado, cidade e comunidades e carrega os estados dele.
  Future<void> selecionarPais(int paisId) async {
    if (paisId == _paisId) return;
    _paisId = paisId;
    _estados = null;
    _estaId = null;
    _muniId = null;
    _municipios = null;
    _comunidades = null;
    notifyListeners();
    await estadosCommand.execute();
  }

  /// Seleciona o estado: limpa a cidade, carrega os municípios e busca as comunidades.
  Future<void> selecionarEstado(int estaId) async {
    if (estaId == _estaId) return;
    _estaId = estaId;
    _muniId = null;
    _municipios = null;
    _comunidades = null;
    _carregandoMunicipios = true;
    notifyListeners();

    final busca = buscarCommand.execute();
    final result = await comunidadeListaUseCase.municipios(estaId);
    if (_estaId == estaId) {
      _carregandoMunicipios = false;
      if (result case Ok(value: final municipios)) {
        _municipios = municipios;
      } else if (result case Error(error: final error)) {
        _municipios = const [];
        Log.print(error.toString(), name: kApp, title: 'Erro');
      }
      notifyListeners();
    }
    await busca;
  }

  /// Seleciona a cidade (nula = todas) e busca de novo.
  Future<void> selecionarCidade(int? muniId) async {
    if (muniId == _muniId) return;
    _muniId = muniId;
    notifyListeners();
    await buscarCommand.execute();
  }

  String? descricao(ComunidadeLocalModel comunidade) => ComunidadeListaUseCase.descricao(comunidade);

  String? linhaEndereco(ComunidadeLocalModel comunidade) => ComunidadeListaUseCase.linhaEndereco(comunidade);

  String? linhaLocal(ComunidadeLocalModel comunidade) => ComunidadeListaUseCase.linhaLocal(comunidade);

  List<(ContatoCampo, String)> preenchidos(ComunidadeContatoModel contato) =>
      ComunidadeContatoUseCase.preenchidos(contato);

  String exibicao(ContatoCampo campo, String valor) => ComunidadeContatoUseCase.exibicao(campo, valor);

  /// O endereço pode ser aberto no mapa ([mapaCommand]).
  bool temMapa(ComunidadeEnderecoModel endereco) => ComunidadeEnderecoUseCase.uriMapa(endereco) != null;

  bool acessivel(ContatoCampo campo, String valor) => ComunidadeContatoUseCase.uri(campo, valor) != null;

  /// Ação ao tocar no contato (ligar, WhatsApp, e-mail ou link).
  ContatoAcao acao(ContatoCampo campo) => ComunidadeContatoUseCase.acao(campo);

  /// Endereço numa linha, para copiar.
  String enderecoCompleto(ComunidadeEnderecoModel endereco) => ComunidadeEnderecoUseCase.enderecoCompleto(endereco);

  EnderecoLinhas linhasDoEndereco(ComunidadeEnderecoModel endereco) =>
      ComunidadeListaUseCase.linhasDoEndereco(endereco);

  String mensagemErro(Exception error) => ComunidadeListaUseCase.mensagemErro(error);

  /// Carrega os países (se ainda não carregados; seleciona o primeiro) e os estados do país selecionado.
  Future<Result<void>> _carregarEstados() async {
    notifyListeners();
    if (_paises == null) {
      final paises = await comunidadeListaUseCase.paises();
      switch (paises) {
        case Ok(value: final value):
          _paises = value;
          _paisId ??= value.firstOrNull?.paisId;
        case Error(error: final error):
          Log.print(error.toString(), name: kApp, title: 'Erro');
          notifyListeners();
          return Result.error(error);
      }
    }
    final paisId = _paisId;
    if (paisId == null) {
      _estados = const [];
      notifyListeners();
      return const Result.ok(null);
    }
    final result = await comunidadeListaUseCase.estados(paisId);
    if (_paisId != paisId) return const Result.ok(null);
    if (result case Ok(value: final estados)) _estados = estados;
    if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');
    notifyListeners();
    return result;
  }

  Future<Result<void>> _buscar() async {
    notifyListeners();
    Result<List<ComunidadeLocalModel>> result;
    (int?, int?) filtro;
    do {
      filtro = (_estaId, _muniId);
      result = await comunidadeListaUseCase.comunidades(
        estaId: filtro.$1,
        muniId: filtro.$2,
        municipiosDoEstado: _municipios,
      );
      // O filtro mudou durante a busca: busca de novo com o atual.
    } while (filtro != (_estaId, _muniId));
    switch (result) {
      case Ok<List<ComunidadeLocalModel>>(value: final value):
        _comunidades = value;
      case Error<List<ComunidadeLocalModel>>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    notifyListeners();
    return result;
  }

  Future<Result<ComunidadeDetalhe>> _detalhe(int comuId) async {
    _detalheDe = comuId;
    _detalheCarregado = null;
    notifyListeners();
    final detalhe = await comunidadeListaUseCase.detalhe(comuId);
    if (_detalheDe == comuId) _detalheCarregado = detalhe;
    notifyListeners();
    return Result.ok(detalhe);
  }

  Future<Result<void>> _carregarParticipacao(ComunidadeLocalModel comunidade) async {
    _participacaoDe = comunidade.comuId;
    _participacao = null;
    notifyListeners();
    final result = await comunidadeListaUseCase.participacao(comunidade);
    if (_participacaoDe == comunidade.comuId) {
      if (result case Ok(value: final value)) _participacao = value;
      if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    notifyListeners();
    return result;
  }

  /// Pedido ou desistência: a nova situação vale se o detalhe ainda é o da comunidade [comuId].
  Future<Result<void>> _atualizarParticipacao(int comuId, Future<Result<Participacao>> gravacao) async {
    notifyListeners();
    final result = await gravacao;
    if (result case Ok(value: final value) when _participacaoDe == comuId) _participacao = value;
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    participacaoCommand.dispose();
    solicitarCommand.dispose();
    cancelarCommand.dispose();
    mensagemLiderancaCommand.dispose();
    estadosCommand.dispose();
    buscarCommand.dispose();
    detalheCommand.dispose();
    acessarCommand.dispose();
    mapaCommand.dispose();
    super.dispose();
  }
}
