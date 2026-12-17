import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/command.dart';
import '../../../data/model/dashboard/dashboard_card_model.dart';
import '../../../data/model/menu/menu_model.dart';
import '../use_case/dashboard_usecase.dart';
import 'dashboard_personalizar_viewmodel.dart';

/// Estado da dashboard: menus ([menuCommand]), quantidade de mensagens não lidas do badge ([naoLidasCommand]) e os
/// cards que o usuário escolheu ver, na ordem dele ([cardsCommand]). Os três carregam no construtor. A view recarrega
/// as não lidas ao voltar de uma tela aberta pelo menu. Sem a escolha (erro ou sem conexão), mostra todos os cards,
/// na ordem padrão.
class DashboardViewmodel extends ChangeNotifier {
  DashboardViewmodel({required this._dashboardUseCase}) {
    menuCommand.execute();
    naoLidasCommand.execute();
    cardsCommand.execute();
  }

  final DashboardUseCase _dashboardUseCase;

  late final Command0<MenuModel> menuCommand = Command0(_menu);
  MenuModel? _menuModel;
  MenuModel? get menuModel => _menuModel;

  /// Recarrega a quantidade de mensagens não lidas. Erro não aparece para o usuário (só no log) e mantém o último
  /// valor carregado.
  late final Command0<int> naoLidasCommand = Command0(_naoLidas);
  int _mensagensNaoLidas = 0;
  int get mensagensNaoLidas => _mensagensNaoLidas;

  /// Texto do badge do menu de mensagens; nulo quando não há não lidas.
  String? get rotuloBadge => DashboardUseCase.rotuloBadge(_mensagensNaoLidas);

  /// Carrega a escolha dos cards. Erro não aparece para o usuário (só no log) e mantém a escolha anterior.
  late final Command0<List<DashboardCardModel>> cardsCommand = Command0(_carregarCards);
  List<DashboardCardModel> _cards = DashboardUseCase.padrao;

  /// A escolha dos cards (todos, na ordem do usuário).
  List<DashboardCardModel> get cards => _cards;

  /// Códigos dos cards visíveis, na ordem do usuário.
  List<String> get visiveis => [
    for (final c in _cards)
      if (c.visivel) c.codigo,
  ];

  /// Estado da escolha dos cards (Personalizar a Dashboard), a partir da escolha atual, sem nova consulta.
  DashboardPersonalizarViewmodel personalizar() =>
      DashboardPersonalizarViewmodel(dashboardUseCase: _dashboardUseCase, cards: _cards);

  /// Usa a escolha recém-gravada (Personalizar a Dashboard), sem nova consulta.
  void usarCards(List<DashboardCardModel> cards) {
    _cards = [...cards];
    notifyListeners();
  }

  Future<Result<List<DashboardCardModel>>> _carregarCards() async {
    final result = await _dashboardUseCase.cards();
    switch (result) {
      case Ok<List<DashboardCardModel>>(value: final value):
        _cards = value;
      case Error<List<DashboardCardModel>>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }

  Future<Result<MenuModel>> _menu() async {
    notifyListeners();

    final result = await _dashboardUseCase.menu();
    switch (result) {
      case Ok<MenuModel>():
        _menuModel = result.value;
      case Error<MenuModel>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }

  Future<Result<int>> _naoLidas() async {
    final result = await _dashboardUseCase.mensagensNaoLidas();
    switch (result) {
      case Ok<int>(value: final total):
        _mensagensNaoLidas = total;
      case Error<int>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }
}
