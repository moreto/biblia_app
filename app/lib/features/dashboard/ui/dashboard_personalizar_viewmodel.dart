import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../config/command.dart';
import '../../../data/model/dashboard/dashboard_card_model.dart';
import '../use_case/dashboard_usecase.dart';

/// Personalizar a Dashboard: os cards que o usuário quer ver e a ordem. A edição acontece num rascunho ([editar]):
/// marcar, arrastar e restaurar o padrão só mudam a tela; [salvarCommand] grava tudo de uma vez e, se a API recusar,
/// o rascunho continua como estava (o erro fica no command). Começa com [cards], a escolha que a Dashboard já tem.
class DashboardPersonalizarViewmodel extends ChangeNotifier {
  DashboardPersonalizarViewmodel({required this.dashboardUseCase, required List<DashboardCardModel> cards})
    : _cards = [...cards],
      _rascunho = [...cards];

  final DashboardUseCase dashboardUseCase;

  late final Command0<List<DashboardCardModel>> salvarCommand = Command0(_salvar);

  List<DashboardCardModel> _cards;
  List<DashboardCardModel> _rascunho;
  bool _descartado = false;

  /// A escolha gravada.
  List<DashboardCardModel> get cards => _cards;

  /// A escolha em edição, na ordem da tela.
  List<DashboardCardModel> get rascunho => _rascunho;

  /// Começa a edição a partir da escolha gravada.
  void editar() {
    _rascunho = [..._cards];
    salvarCommand.clearResult();
    _avisar();
  }

  /// Move o card da posição [de] para [para] (a posição final, como no `onReorderItem` do `ReorderableListView`).
  void mover(int de, int para) {
    final lista = [..._rascunho];
    final card = lista.removeAt(de);
    lista.insert(para.clamp(0, lista.length), card);
    _rascunho = lista;
    _avisar();
  }

  /// Mostra ou esconde o card da posição [indice].
  void alternar(int indice, bool visivel) {
    _rascunho = [for (final (i, c) in _rascunho.indexed) i == indice ? c.comVisivel(visivel) : c];
    _avisar();
  }

  /// Volta o rascunho para todos os cards, na ordem padrão (só grava ao salvar).
  void restaurarPadrao() {
    _rascunho = DashboardUseCase.padrao;
    _avisar();
  }

  Future<Result<List<DashboardCardModel>>> _salvar() async {
    final result = await dashboardUseCase.salvarCards(_rascunho);
    if (result case Ok(:final value)) {
      _cards = value;
      _rascunho = [...value];
    }
    _avisar();
    return result;
  }

  void _avisar() {
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    salvarCommand.dispose();
    super.dispose();
  }
}
