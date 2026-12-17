import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../data/model/dashboard/dashboard_card_model.dart';
import '../../../data/model/menu/menu_model.dart';
import 'dashboard_repository.dart';

class DashboardRepositoryImpl implements DashboardRepository {
  @override
  Future<Result<MenuModel>> menu() async {
    try {
      final response = await DioProvider.of(ApiCore.menu).request(verb: Verb.get);
      switch (response) {
        case Ok(value: final value) when value is Map:
          return Result.ok(MenuModel.fromJson(Map<String, dynamic>.from(value)));
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'erroApi'));
      }
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Lê `{ "total": n }`; `total` ausente ou que não seja número vira `respostaApiInvalida`.
  @override
  Future<Result<int>> mensagensNaoLidas() async {
    try {
      final response = await DioProvider.of(ApiCore.mensagemNaoLidas).request(verb: Verb.get);
      switch (response) {
        case Ok(value: final value) when value is Map && value['total'] is num:
          return Result.ok((value['total'] as num).toInt());
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  @override
  Future<Result<List<DashboardCardModel>>> cards() => _cards(Verb.get);

  @override
  Future<Result<List<DashboardCardModel>>> salvarCards(List<DashboardCardModel> cards) =>
      _cards(Verb.put, body: DashboardCardModel.corpo(cards));

  /// GET e PUT respondem a mesma lista; resposta que não seja lista vira `respostaApiInvalida`.
  Future<Result<List<DashboardCardModel>>> _cards(Verb verb, {Map<String, dynamic>? body}) async {
    try {
      final response = await DioProvider.of(ApiCore.dashboardCards).request(verb: verb, body: body);
      switch (response) {
        case Ok(value: final value) when value is List:
          return Result.ok([
            for (final item in value)
              if (item is Map) DashboardCardModel.fromJson(Map<String, dynamic>.from(item)),
          ]);
        case Error(error: final error):
          return Result.error(error);
        default:
          return Result.error(HandledException(message: 'respostaApiInvalida'));
      }
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }
}
