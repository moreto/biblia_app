import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../config/acesso_offline.dart';
import '../../../../data/model/healt_model.dart';
import '../use_case/home_usecase.dart';

class HomeViewmodel extends ChangeNotifier {
  HomeViewmodel({required this.homeUseCase, this.acessoOffline}) {
    healtCommand.execute();
  }

  final HomeUseCase homeUseCase;

  /// Leitura offline sem login (atalho na home quando disponível); nulo esconde o atalho (ex.: testes).
  final AcessoOffline? acessoOffline;

  late final Command0<HealtModel> healtCommand = Command0(_healt);

  Future<Result<HealtModel>> _healt() async {
    notifyListeners();

    final result = await homeUseCase.healt();
    if (result case Error<HealtModel>(error: final error)) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }
}
