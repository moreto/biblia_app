import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_cargo_model.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../data/model/usuario/usuario_resumo_model.dart';
import '../../comunidade/ui/comunidade_selecao.dart';
import '../../comunidade/use_case/comunidade_usecase.dart';
import '../../comunidade_lista/use_case/comunidade_lista_usecase.dart';
import '../use_case/comunidade_humanograma_usecase.dart';

/// Estado da aba "Liderança": humanograma (pessoas e cargos) da comunidade selecionada.
///
/// - Carrega sob demanda: [abrir] executa [carregarCommand] (comunidades, cargos e a liderança da selecionada) na
///   primeira vez que a aba é aberta e depois de [invalidar] (chamado quando as comunidades mudam).
/// - [selecionarCommand] troca a comunidade e carrega a liderança dela; [selecionar] também serve antes do
///   carregamento (ex.: "Liderança" no menu da comunidade), guardando a escolha para quando carregar.
/// - [salvarCommand] e [excluirCommand] gravam e recarregam a liderança da selecionada.
/// - Uma atualização que falha mantém a última lista.
/// - Quem tem subordinados pode ser recolhido ([alternarRecolhido]): a lista ([estruturaVisivel]) esconde os
///   subordinados dele. Trocar de comunidade expande todos.
class ComunidadeHumanogramaViewmodel extends ChangeNotifier {
  ComunidadeHumanogramaViewmodel({required this.comunidadeHumanogramaUseCase, ComunidadeSelecao? selecao})
    : _selecao = selecao ?? ComunidadeSelecao();

  final ComunidadeHumanogramaUseCase comunidadeHumanogramaUseCase;

  /// Comunidade escolhida, compartilhada com as outras abas.
  final ComunidadeSelecao _selecao;

  late final Command0<void> carregarCommand = Command0(_carregar);
  late final Command1<void, int> selecionarCommand = Command1(_selecionar);
  late final Command1<ComunidadeHumanogramaModel, ComunidadeHumanogramaModel> salvarCommand = Command1(_salvar);
  late final Command1<void, ComunidadeHumanogramaModel> excluirCommand = Command1(_excluir);

  List<ComunidadeResumo>? _comunidades;

  /// Comunidades selecionáveis; nula até o primeiro carregamento concluir.
  List<ComunidadeResumo>? get comunidades => _comunidades;

  ComunidadeResumo? _selecionada;
  ComunidadeResumo? get selecionada => _selecionada;

  /// Comunidade pedida antes (ou durante) o carregamento.
  int? _comuIdPedido;

  List<ComunidadeHumanogramaModel> _lideranca = const [];

  /// Liderança da comunidade selecionada.
  List<ComunidadeHumanogramaModel> get lideranca => _lideranca;

  /// [lideranca] na estrutura hierárquica (cada pessoa abaixo do superior).
  List<LiderancaNo> get estrutura => ComunidadeListaUseCase.hierarquia(_lideranca);

  /// `chumId` de quem está recolhido.
  final _recolhidos = <int>{};

  /// [estrutura] sem os subordinados de quem está recolhido: a lista da aba.
  List<LiderancaNo> get estruturaVisivel => ComunidadeListaUseCase.visiveis(estrutura, _recolhidos);

  /// Subordinados diretos de cada pessoa (`chumId`), para o contador do botão de recolher.
  Map<int, int> get subordinados => ComunidadeListaUseCase.subordinadosDiretos(estrutura);

  bool isRecolhido(ComunidadeHumanogramaModel pessoa) => _recolhidos.contains(pessoa.chumId);

  /// Recolhe ou expande os subordinados da [pessoa].
  void alternarRecolhido(ComunidadeHumanogramaModel pessoa) {
    final chumId = pessoa.chumId;
    if (chumId == null) return;
    if (!_recolhidos.remove(chumId)) _recolhidos.add(chumId);
    notifyListeners();
  }

  /// Opções de superior no formulário da [pessoa] (nula = inclusão).
  List<LiderancaNo> superioresPara(ComunidadeHumanogramaModel? pessoa) =>
      ComunidadeHumanogramaUseCase.superioresPara(pessoa, _lideranca);

  List<ComunidadeHumanogramaCargoModel> _cargos = const [];

  /// Opções de cargo do formulário (vazia se o catálogo não carregou).
  List<ComunidadeHumanogramaCargoModel> get cargos => _cargos;

  bool _desatualizado = true;

  /// Carregamento, troca de comunidade, gravação ou exclusão em andamento.
  bool get ocupado =>
      carregarCommand.running || selecionarCommand.running || salvarCommand.running || excluirCommand.running;

  int get buscaMinimo => ComunidadeHumanogramaUseCase.buscaMinimo;

  /// O usuário logado, para "Eu mesmo"; nulo sem sessão ou se ele já está na liderança (exceto em [editando]).
  UsuarioResumoModel? eu({ComunidadeHumanogramaModel? editando}) {
    final eu = comunidadeHumanogramaUseCase.eu;
    if (eu == null) return null;
    final ocupado = _lideranca.any((p) => p.usuaId == eu.usuaId && p.chumId != editando?.chumId);
    return ocupado ? null : eu;
  }

  /// Busca usuários para a liderança (sem quem já está nela, exceto [editando]).
  Future<Result<List<UsuarioResumoModel>>> buscar(String texto, {ComunidadeHumanogramaModel? editando}) =>
      comunidadeHumanogramaUseCase.buscar(texto, _lideranca, editando: editando);

  String? validar(ComunidadeHumanogramaModel pessoa) => ComunidadeHumanogramaUseCase.validar(pessoa, _lideranca);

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

  Future<Result<void>> _carregar() async {
    notifyListeners();

    final (result, cargos) = await (
      comunidadeHumanogramaUseCase.comunidades(),
      comunidadeHumanogramaUseCase.cargos(),
    ).wait;
    if (cargos case Ok(value: final value)) _cargos = value;
    if (cargos case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');

    switch (result) {
      case Ok<List<ComunidadeResumo>>(value: final comunidades):
        final selecionada = comunidadeHumanogramaUseCase.selecionada(
          comunidades,
          _comuIdPedido ?? _selecao.comuId ?? _selecionada?.comunidade.comuId,
        );
        final lideranca = await _liderancaDe(selecionada);
        if (lideranca case Error(error: final error)) {
          notifyListeners();
          return Result.error(error);
        }
        _comunidades = comunidades;
        _selecionada = selecionada;
        _lideranca = (lideranca as Ok<List<ComunidadeHumanogramaModel>>).value;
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
    final selecionada = comunidadeHumanogramaUseCase.selecionada(comunidades, comuId);
    if (selecionada?.comunidade.comuId == _selecionada?.comunidade.comuId) return const Result.ok(null);
    notifyListeners();

    final result = await _liderancaDe(selecionada);
    if (result case Ok(value: final lideranca)) {
      _selecionada = selecionada;
      _lideranca = lideranca;
      _recolhidos.clear();
    }

    notifyListeners();
    return result;
  }

  Future<Result<ComunidadeHumanogramaModel>> _salvar(ComunidadeHumanogramaModel pessoa) async {
    notifyListeners();
    final result = await comunidadeHumanogramaUseCase.salvar(pessoa, _lideranca);
    if (result is Ok) await _recarregar();
    notifyListeners();
    return result;
  }

  Future<Result<void>> _excluir(ComunidadeHumanogramaModel pessoa) async {
    notifyListeners();
    final result = await comunidadeHumanogramaUseCase.excluir(pessoa);
    if (result is Ok) await _recarregar();
    notifyListeners();
    return result;
  }

  /// Recarrega a liderança da selecionada; falha mantém a lista atual.
  Future<void> _recarregar() async {
    final result = await _liderancaDe(_selecionada);
    if (result case Ok(value: final lideranca)) _lideranca = lideranca;
  }

  Future<Result<List<ComunidadeHumanogramaModel>>> _liderancaDe(ComunidadeResumo? resumo) async {
    final comuId = resumo?.comunidade.comuId;
    if (comuId == null) return const Result.ok([]);
    final result = await comunidadeHumanogramaUseCase.humanograma(comuId);
    if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');
    return result;
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    selecionarCommand.dispose();
    salvarCommand.dispose();
    excluirCommand.dispose();
    super.dispose();
  }
}
