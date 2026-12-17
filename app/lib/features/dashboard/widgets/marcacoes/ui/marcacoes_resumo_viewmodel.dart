import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../use_case/marcacoes_resumo_usecase.dart';

/// Estado do card "Marcações do texto" da dashboard ([MarcacoesResumoUseCase]). Ao ser criado executa
/// [carregarCommand]; um recarregamento que falha mantém o resumo anterior.
class MarcacoesResumoViewmodel extends ChangeNotifier {
  MarcacoesResumoViewmodel({required this.marcacoesResumoUseCase}) {
    carregarCommand.execute();
  }

  final MarcacoesResumoUseCase marcacoesResumoUseCase;

  late final Command0<void> carregarCommand = Command0(_carregar);

  /// Resumo; nulo até o primeiro carregamento concluir.
  ResumoMarcacoes? _resumo;
  ResumoMarcacoes? get resumo => _resumo;

  LeituraDestino destino(CapituloMarcado capitulo) => marcacoesResumoUseCase.destino(capitulo);

  /// Recarrega, salvo se já houver um carregamento em andamento (ao voltar de outra tela ou ao retomar o app).
  void atualizar() {
    if (!carregarCommand.running) carregarCommand.execute();
  }

  Future<Result<void>> _carregar() async {
    notifyListeners();

    final result = await marcacoesResumoUseCase.carregar();
    switch (result) {
      case Ok<ResumoMarcacoes>(value: final value):
        _resumo = value;
        notifyListeners();
        return const Result.ok(null);
      case Error<ResumoMarcacoes>(error: final error):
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
