import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../../../comunidade/comunidade_evento/use_case/comunidade_evento_usecase.dart';

/// Estado do card "Próximos eventos" da Dashboard: as próximas datas (30 dias) das comunidades do usuário e dos
/// eventos públicos que respondeu ([ComunidadeEventoUseCase.proximos]). Ao ser criado executa [carregarCommand]; um
/// recarregamento que falha mantém a lista anterior.
class ProximosEventosViewmodel extends ChangeNotifier {
  ProximosEventosViewmodel({required this.comunidadeEventoUseCase}) {
    carregarCommand.execute();
  }

  final ComunidadeEventoUseCase comunidadeEventoUseCase;

  /// Quantas datas o card mostra.
  static const maximo = 3;

  late final Command0<void> carregarCommand = Command0(_carregar);

  List<EventoOcorrenciaModel>? _eventos;

  /// Próximas datas (no máximo [maximo]); nula até o primeiro carregamento concluir.
  List<EventoOcorrenciaModel>? get eventos => _eventos;

  /// Recarrega, salvo se já houver um carregamento em andamento (ao voltar de outra tela ou ao retomar o app).
  void atualizar() {
    if (!carregarCommand.running) carregarCommand.execute();
  }

  Future<Result<void>> _carregar() async {
    notifyListeners();
    final result = await comunidadeEventoUseCase.proximos();
    switch (result) {
      case Ok(:final value):
        _eventos = value.take(maximo).toList();
        notifyListeners();
        return const Result.ok(null);
      case Error(:final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        notifyListeners();
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    super.dispose();
  }
}
