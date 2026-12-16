import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../comunidade_lista/ui/comunidade_lista_viewmodel.dart';
import '../use_case/comunidade_participo_usecase.dart';

/// Estado da tela "Comunidades que participo".
///
/// - Ao criar, [carregarCommand] carrega as comunidades; ele também atualiza (AppBar ou puxar para baixo).
/// - [comunidades] é nula até o primeiro carregamento dar certo; depois, um erro mantém a lista.
/// - [detalhe] é o viewmodel do detalhe (o mesmo dialog de "Encontrar comunidades"), sem carregar estados.
class ComunidadeParticipoViewmodel extends ChangeNotifier {
  ComunidadeParticipoViewmodel({required this.comunidadeParticipoUseCase, required this.detalhe}) {
    carregarCommand.execute();
  }

  final ComunidadeParticipoUseCase comunidadeParticipoUseCase;

  /// Detalhe da comunidade tocada (endereços, contatos, liderança, membros e participação).
  final ComunidadeListaViewmodel detalhe;

  late final Command0<void> carregarCommand = Command0(_carregar);

  List<ComunidadeLocalModel>? _comunidades;

  /// Comunidades com vínculo ativo; nula antes do primeiro carregamento.
  List<ComunidadeLocalModel>? get comunidades => _comunidades;

  Future<Result<void>> _carregar() async {
    notifyListeners();
    final result = await comunidadeParticipoUseCase.comunidades();
    switch (result) {
      case Ok(value: final value):
        _comunidades = value;
      case Error(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    detalhe.dispose();
    super.dispose();
  }
}
