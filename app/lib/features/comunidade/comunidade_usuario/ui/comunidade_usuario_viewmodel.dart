import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_solicitacao_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../../../data/model/usuario/usuario_resumo_model.dart';
import '../../comunidade/ui/comunidade_selecao.dart';
import '../../comunidade/use_case/comunidade_usecase.dart';
import '../use_case/comunidade_usuario_usecase.dart';

/// Estado da aba "Participantes": usuários vinculados à comunidade selecionada.
///
/// - Carrega sob demanda: [abrir] executa [carregarCommand] (comunidades e usuários da selecionada) na primeira
///   vez que a aba é aberta e depois de [invalidar] (chamado quando as comunidades mudam).
/// - [selecionarCommand] troca a comunidade e carrega os usuários dela; [selecionar] também serve antes do
///   carregamento (ex.: "Participantes" no menu da comunidade), guardando a escolha para quando carregar.
/// - [buscar] procura usuários para adicionar (só a resposta da busca mais recente vale); [adicionarCommand],
///   [ativarCommand] (ativa/desativa) e [removerCommand] gravam e recarregam os usuários da selecionada.
/// - [pendentes] são os pedidos para entrar na selecionada (carregados junto com os usuários; falha deixa a lista
///   anterior). [responderCommand] aprova ou recusa um pedido e recarrega usuários e pedidos.
/// - Uma atualização que falha mantém a última lista.
class ComunidadeUsuarioViewmodel extends ChangeNotifier {
  ComunidadeUsuarioViewmodel({required this.comunidadeUsuarioUseCase, ComunidadeSelecao? selecao})
    : _selecao = selecao ?? ComunidadeSelecao();

  final ComunidadeUsuarioUseCase comunidadeUsuarioUseCase;

  /// Comunidade escolhida, compartilhada com as outras abas.
  final ComunidadeSelecao _selecao;

  late final Command0<void> carregarCommand = Command0(_carregar);
  late final Command1<void, int> selecionarCommand = Command1(_selecionar);
  late final Command1<ComunidadeUsuarioModel, UsuarioResumoModel> adicionarCommand = Command1(_adicionar);
  late final Command1<ComunidadeUsuarioModel, ComunidadeUsuarioModel> ativarCommand = Command1(_ativar);
  late final Command1<void, ComunidadeUsuarioModel> removerCommand = Command1(_remover);

  /// Aprova (`true`) ou recusa (`false`) um pedido para entrar; o resultado é a decisão.
  late final Command1<bool, (ComunidadeSolicitacaoModel, bool)> responderCommand = Command1(_responder);

  List<ComunidadeSolicitacaoModel> _pendentes = const [];

  /// Pedidos pendentes para entrar na comunidade selecionada.
  List<ComunidadeSolicitacaoModel> get pendentes => _pendentes;

  List<ComunidadeResumo>? _comunidades;

  /// Comunidades selecionáveis; nula até o primeiro carregamento concluir.
  List<ComunidadeResumo>? get comunidades => _comunidades;

  ComunidadeResumo? _selecionada;
  ComunidadeResumo? get selecionada => _selecionada;

  /// Comunidade pedida antes (ou durante) o carregamento.
  int? _comuIdPedido;

  List<ComunidadeUsuarioModel> _usuarios = const [];

  /// Usuários da comunidade selecionada (ativos primeiro).
  List<ComunidadeUsuarioModel> get usuarios => _usuarios;

  bool _desatualizado = true;

  /// Carregamento, troca de comunidade ou gravação em andamento.
  bool get ocupado =>
      carregarCommand.running ||
      selecionarCommand.running ||
      adicionarCommand.running ||
      ativarCommand.running ||
      removerCommand.running ||
      responderCommand.running;

  // busca de usuários para adicionar

  int _buscaSequencia = 0;
  bool _buscando = false;
  bool _buscou = false;
  String? _erroBusca;
  List<UsuarioResumoModel> _encontrados = const [];

  bool get buscando => _buscando;

  /// Já houve busca com texto suficiente (para mostrar "nenhum usuário encontrado").
  bool get buscou => _buscou;
  String? get erroBusca => _erroBusca;
  List<UsuarioResumoModel> get encontrados => _encontrados;

  int get buscaMinimo => ComunidadeUsuarioUseCase.buscaMinimo;

  /// A aba foi aberta: carrega se ainda não carregou ou se as comunidades mudaram.
  void abrir() {
    if (_desatualizado) {
      if (!carregarCommand.running) carregarCommand.execute();
      return;
    }
    // Outra aba escolheu outra comunidade: esta acompanha.
    final comuId = _selecao.comuId;
    if (comuId != null && comuId != _selecionada?.comunidade.comuId && !ocupado) selecionarCommand.execute(comuId);
  }

  /// As comunidades mudaram (inclusão, alteração ou exclusão): a próxima abertura recarrega.
  void invalidar() => _desatualizado = true;

  /// Seleciona a comunidade [comuId]: se já carregou e não há mudança pendente, troca agora; senão vale no
  /// próximo carregamento.
  void selecionar(int comuId) {
    _selecao.comuId = comuId;
    if (_comunidades != null && !_desatualizado && !carregarCommand.running) {
      selecionarCommand.execute(comuId);
    } else {
      _comuIdPedido = comuId;
    }
  }

  /// Busca usuários para adicionar pelo [texto] (nome ou nome de usuário), sem os que já estão na comunidade.
  Future<void> buscar(String texto) async {
    final sequencia = ++_buscaSequencia;
    _buscando = true;
    _erroBusca = null;
    notifyListeners();

    final result = await comunidadeUsuarioUseCase.buscar(texto, _usuarios);
    if (sequencia != _buscaSequencia) return;
    switch (result) {
      case Ok<List<UsuarioResumoModel>>(value: final value):
        _encontrados = value;
      case Error<List<UsuarioResumoModel>>(error: final error):
        _encontrados = const [];
        _erroBusca = ComunidadeUsuarioUseCase.mensagemErro(error);
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    _buscou = texto.trim().length >= buscaMinimo;
    _buscando = false;
    notifyListeners();
  }

  /// Limpa a busca (ao abrir/fechar o diálogo de adicionar).
  void limparBusca() {
    _buscaSequencia++;
    _buscando = false;
    _buscou = false;
    _erroBusca = null;
    _encontrados = const [];
  }

  String? nomeExibicao({String? udetNome, String? udetUsuario}) =>
      ComunidadeUsuarioUseCase.nomeExibicao(udetNome: udetNome, udetUsuario: udetUsuario);

  String iniciais({String? udetNome, String? udetUsuario}) =>
      ComunidadeUsuarioUseCase.iniciais(udetNome: udetNome, udetUsuario: udetUsuario);

  Future<Result<void>> _carregar() async {
    notifyListeners();

    final result = await comunidadeUsuarioUseCase.comunidades();
    switch (result) {
      case Ok<List<ComunidadeResumo>>(value: final comunidades):
        final selecionada = comunidadeUsuarioUseCase.selecionada(
          comunidades,
          _comuIdPedido ?? _selecao.comuId ?? _selecionada?.comunidade.comuId,
        );
        final usuarios = await _usuariosDe(selecionada);
        if (usuarios case Error(error: final error)) {
          notifyListeners();
          return Result.error(error);
        }
        _comunidades = comunidades;
        _selecionada = selecionada;
        _usuarios = (usuarios as Ok<List<ComunidadeUsuarioModel>>).value;
        _pendentes = await _pendentesDe(selecionada) ?? const [];
        _comuIdPedido = null;
        _selecao.comuId ??= selecionada?.comunidade.comuId;
        _desatualizado = false;
        notifyListeners();
        return const Result.ok(null);
      case Error<List<ComunidadeResumo>>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _selecionar(int comuId) async {
    final comunidades = _comunidades ?? const [];
    final selecionada = comunidadeUsuarioUseCase.selecionada(comunidades, comuId);
    if (selecionada?.comunidade.comuId == _selecionada?.comunidade.comuId) return const Result.ok(null);
    notifyListeners();

    final result = await _usuariosDe(selecionada);
    if (result case Ok(value: final usuarios)) {
      _selecionada = selecionada;
      _usuarios = usuarios;
      _pendentes = await _pendentesDe(selecionada) ?? const [];
    }

    notifyListeners();
    return result;
  }

  Future<Result<ComunidadeUsuarioModel>> _adicionar(UsuarioResumoModel usuario) async {
    notifyListeners();
    final result = await comunidadeUsuarioUseCase.adicionar(_selecionada?.comunidade.comuId, usuario, _usuarios);
    if (result is Ok) {
      await _recarregarUsuarios();
      // Quem entrou some do resultado da busca.
      _encontrados = _encontrados.where((u) => u.usuaId != usuario.usuaId).toList(growable: false);
    }
    notifyListeners();
    return result;
  }

  Future<Result<ComunidadeUsuarioModel>> _ativar(ComunidadeUsuarioModel membro) async {
    notifyListeners();
    final result = await comunidadeUsuarioUseCase.alternarAtivo(membro);
    if (result is Ok) await _recarregarUsuarios();
    notifyListeners();
    return result;
  }

  Future<Result<void>> _remover(ComunidadeUsuarioModel membro) async {
    notifyListeners();
    final result = await comunidadeUsuarioUseCase.remover(membro);
    if (result is Ok) await _recarregarUsuarios();
    notifyListeners();
    return result;
  }

  Future<Result<bool>> _responder((ComunidadeSolicitacaoModel, bool) item) async {
    notifyListeners();
    final result = await comunidadeUsuarioUseCase.responder(item.$1, aprovar: item.$2);
    if (result is Ok) await _recarregarUsuarios();
    notifyListeners();
    return result;
  }

  /// Recarrega os usuários e os pedidos da selecionada; falha mantém a lista atual.
  Future<void> _recarregarUsuarios() async {
    final result = await _usuariosDe(_selecionada);
    if (result case Ok(value: final usuarios)) _usuarios = usuarios;
    _pendentes = await _pendentesDe(_selecionada) ?? _pendentes;
  }

  /// Pedidos pendentes da comunidade; nulo se a consulta falhar (registrado no log).
  Future<List<ComunidadeSolicitacaoModel>?> _pendentesDe(ComunidadeResumo? resumo) async {
    final comuId = resumo?.comunidade.comuId;
    if (comuId == null) return const [];
    final result = await comunidadeUsuarioUseCase.pendentes(comuId);
    switch (result) {
      case Ok(value: final pendentes):
        return pendentes;
      case Error(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        return null;
    }
  }

  String mensagemResposta({required bool aprovada}) => ComunidadeUsuarioUseCase.mensagemResposta(aprovada: aprovada);

  Future<Result<List<ComunidadeUsuarioModel>>> _usuariosDe(ComunidadeResumo? resumo) async {
    final comuId = resumo?.comunidade.comuId;
    if (comuId == null) return const Result.ok([]);
    final result = await comunidadeUsuarioUseCase.usuarios(comuId);
    if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');
    return result;
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    selecionarCommand.dispose();
    adicionarCommand.dispose();
    ativarCommand.dispose();
    removerCommand.dispose();
    responderCommand.dispose();
    super.dispose();
  }
}
