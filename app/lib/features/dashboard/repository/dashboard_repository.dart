import 'package:commons/commons.dart';

import '../../../data/model/dashboard/dashboard_card_model.dart';
import '../../../data/model/menu/menu_model.dart';

abstract class DashboardRepository {
  Future<Result<MenuModel>> menu();

  /// Quantidade de mensagens não lidas e não arquivadas do usuário logado (`GET /v1/mensagem-usuario/nao-lidas`).
  Future<Result<int>> mensagensNaoLidas();

  /// Os cards da Dashboard na ordem do usuário (`GET /v1/usuario-configuracao/dashboard`; sem escolha gravada, todos
  /// visíveis, na ordem padrão).
  Future<Result<List<DashboardCardModel>>> cards();

  /// Grava a lista inteira, na ordem dela (`PUT /v1/usuario-configuracao/dashboard`); devolve os cards como [cards].
  Future<Result<List<DashboardCardModel>>> salvarCards(List<DashboardCardModel> cards);
}
