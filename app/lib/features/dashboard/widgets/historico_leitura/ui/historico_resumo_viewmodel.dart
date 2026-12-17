import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/biblia/capitulo_lido_model.dart';
import '../../../../../data/model/biblia/versao_model.dart';
import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../../../../historico_leitura/use_case/historico_leitura_usecase.dart';

/// Estado do card "Histórico de leitura" da dashboard: um resumo do histórico da tela `/historico-leitura`, com as
/// mesmas regras ([HistoricoLeituraUseCase]).
///
/// Ao ser criado executa [carregarCommand]: versões (só na primeira vez) e o histórico na versão escolhida pelo
/// usuário. A versão é lida de novo a cada carregamento, porque pode ter mudado na leitura ou no histórico. Um
/// recarregamento que falha mantém o resumo anterior.
class HistoricoResumoViewmodel extends ChangeNotifier {
  HistoricoResumoViewmodel({required this.historicoLeituraUseCase}) {
    carregarCommand.execute();
  }

  final HistoricoLeituraUseCase historicoLeituraUseCase;

  late final Command0<void> carregarCommand = Command0(_carregar);

  List<VersaoModel> _versoes = const [];

  VersaoModel? _versao;
  VersaoModel? get versao => _versao;

  /// Histórico da versão, do mais recente para o mais antigo; nulo até o primeiro carregamento concluir.
  List<CapituloLidoModel>? _historico;
  List<CapituloLidoModel>? get historico => _historico;

  ResumoHistorico get resumo => historicoLeituraUseCase.resumo(_historico ?? const []);

  /// Capítulo em andamento lido mais recentemente; nulo se não há capítulo em andamento.
  CapituloLidoModel? get continuar => historicoLeituraUseCase.continuar(_historico ?? const []);

  double fracao(CapituloLidoModel capitulo) => historicoLeituraUseCase.fracao(capitulo);

  /// Ponto da leitura do [capitulo], na versão do histórico; nulo antes de haver versão.
  LeituraDestino? destino(CapituloLidoModel capitulo) {
    final versao = _versao;
    return versao == null ? null : historicoLeituraUseCase.destino(versao.versaId, capitulo);
  }

  /// Recarrega, salvo se já houver um carregamento em andamento (ao voltar de outra tela ou ao retomar o app).
  void atualizar() {
    if (!carregarCommand.running) carregarCommand.execute();
  }

  Future<Result<void>> _carregar() async {
    notifyListeners();

    if (_versoes.isEmpty) {
      final versoes = await historicoLeituraUseCase.versoes();
      switch (versoes) {
        case Ok<List<VersaoModel>>(value: final value):
          _versoes = value;
        case Error<List<VersaoModel>>(error: final error):
          Log.print(error.toString(), name: kApp, title: 'Erro');
          notifyListeners();
          return Result.error(error);
      }
    }

    final versao = historicoLeituraUseCase.versaoInicial(_versoes);
    if (versao == null) {
      notifyListeners();
      return Result.error(HandledException(message: 'nenhumaVersaoDisponivel'));
    }

    final result = await historicoLeituraUseCase.historico(versao.versaId);
    switch (result) {
      case Ok<List<CapituloLidoModel>>(value: final value):
        _versao = versao;
        _historico = value;
      case Error<List<CapituloLidoModel>>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return switch (result) {
      Ok() => const Result.ok(null),
      Error(error: final error) => Result.error(error),
    };
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    super.dispose();
  }
}
