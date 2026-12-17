import 'package:commons/commons.dart';

import '../../../data/model/dashboard/dashboard_card_model.dart';
import '../../../data/model/menu/menu_model.dart';
import '../../../routing/routes.dart';
import '../repository/dashboard_repository.dart';
import '../ui/dashboard_cards.dart';

/// Regras da dashboard:
/// - [menu] carrega os menus de `/v1/menu`;
/// - [mensagensNaoLidas] conta as mensagens não lidas e não arquivadas (badge do menu de mensagens); o total nunca é
///   negativo;
/// - [contemMensagens] indica se o menu leva à tela de mensagens (rota [Routes.mensagemLista]) por ele mesmo ou por
///   um filho, em qualquer nível: é nesse menu que o badge aparece;
/// - [rotuloBadge] é o texto do badge: nulo (sem badge) quando não há não lidas e "99+" acima de 99.
/// - [cards] e [salvarCards]: os cards da Dashboard que o usuário quer ver e a ordem (Personalizar a Dashboard),
///   sempre passados por [normalizar]; [salvarCards] exige ao menos um card visível.
class DashboardUseCase {
  DashboardUseCase({required this.dashboardRepository});

  final DashboardRepository dashboardRepository;

  /// Maior quantidade mostrada por extenso no badge; acima dela, "99+".
  static const kBadgeMaximo = 99;

  Future<Result<MenuModel>> menu() async {
    final result = await dashboardRepository.menu();
    switch (result) {
      case Ok<MenuModel>():
        return Result.ok(result.value);
      case Error<MenuModel>():
        return Result.error(result.error);
    }
  }

  Future<Result<int>> mensagensNaoLidas() async {
    final result = await dashboardRepository.mensagensNaoLidas();
    switch (result) {
      case Ok<int>(value: final total):
        return Result.ok(total < 0 ? 0 : total);
      case Error<int>():
        return result;
    }
  }

  /// Todos os cards visíveis, na ordem padrão: a de quem nunca personalizou e a usada sem conexão.
  static List<DashboardCardModel> get padrao => [
    for (final codigo in DashboardCards.codigos) DashboardCardModel(codigo: codigo),
  ];

  /// Os cards na ordem do usuário, só os que o app conhece; os que a API não mandou entram visíveis, no fim.
  Future<Result<List<DashboardCardModel>>> cards() async {
    final result = await dashboardRepository.cards();
    return switch (result) {
      Ok(:final value) => Result.ok(normalizar(value)),
      Error(:final error) => Result.error(error),
    };
  }

  /// Grava a escolha (a lista inteira, na ordem dela). Exige ao menos um card visível (`dashboardNenhumCard`).
  Future<Result<List<DashboardCardModel>>> salvarCards(List<DashboardCardModel> cards) async {
    final lista = normalizar(cards);
    if (!lista.any((c) => c.visivel)) {
      return Result.error(HandledException(message: 'dashboardNenhumCard'));
    }
    final result = await dashboardRepository.salvarCards(lista);
    return switch (result) {
      Ok(:final value) => Result.ok(normalizar(value)),
      Error(:final error) => Result.error(error),
    };
  }

  /// Tira o código que o app não conhece (um card de uma versão mais nova) e o repetido, e põe no fim, visível, o card
  /// que faltar (um card novo do app que a API ainda não tem).
  static List<DashboardCardModel> normalizar(List<DashboardCardModel> cards) {
    final vistos = <String>{};
    return [
      for (final c in cards)
        if (DashboardCards.codigos.contains(c.codigo) && vistos.add(c.codigo)) c,
      for (final codigo in DashboardCards.codigos)
        if (!vistos.contains(codigo)) DashboardCardModel(codigo: codigo),
    ];
  }

  /// Índice do item da dashboard no menu inferior: o que leva a [Routes.dashboard] ou, se nenhum levar, o primeiro.
  /// A seleção do menu inferior fica sempre nele (os outros itens abrem outras telas por cima).
  static int indiceDashboard(List<Menu> menus) {
    final indice = menus.indexWhere((menu) => menu.menuRota == Routes.dashboard);
    return indice < 0 ? 0 : indice;
  }

  static bool contemMensagens(Menu menu) =>
      menu.menuRota == Routes.mensagemLista || (menu.children ?? const []).any(contemMensagens);

  static String? rotuloBadge(int total) {
    if (total <= 0) return null;
    return total > kBadgeMaximo ? '$kBadgeMaximo+' : '$total';
  }
}
