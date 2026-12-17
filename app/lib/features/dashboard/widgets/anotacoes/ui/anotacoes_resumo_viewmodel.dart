import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../../../../anotacoes/use_case/minhas_anotacoes_usecase.dart';

/// Resumo das anotações para o card: totais e as mais recentes.
typedef ResumoAnotacoes = ({int anotacoes, int tags, int capitulos, List<AnotacaoItem> recentes});

/// Estado do card "Minhas anotações" da dashboard: um resumo da tela `/minhas-anotacoes`, com as mesmas regras
/// ([MinhasAnotacoesUseCase]: sincroniza e lista as anotações do aparelho, da mais recente para a mais antiga).
///
/// Ao ser criado executa [carregarCommand]. Um recarregamento que falha mantém o resumo anterior.
class AnotacoesResumoViewmodel extends ChangeNotifier {
  AnotacoesResumoViewmodel({required this.minhasAnotacoesUseCase}) {
    carregarCommand.execute();
  }

  final MinhasAnotacoesUseCase minhasAnotacoesUseCase;

  /// Quantas anotações recentes o card mostra.
  static const kRecentes = 2;

  late final Command0<void> carregarCommand = Command0(_carregar);

  /// Resumo; nulo até o primeiro carregamento concluir.
  ResumoAnotacoes? _resumo;
  ResumoAnotacoes? get resumo => _resumo;

  /// Ponto da leitura da anotação: o capítulo, na versão em que ela foi feita.
  LeituraDestino destino(AnotacaoItem item) => minhasAnotacoesUseCase.destino(item);

  /// Recarrega, salvo se já houver um carregamento em andamento (ao voltar de outra tela ou ao retomar o app).
  void atualizar() {
    if (!carregarCommand.running) carregarCommand.execute();
  }

  /// Totais e as [kRecentes] mais recentes de [itens] (já na ordem da mais recente).
  static ResumoAnotacoes resumir(List<AnotacaoItem> itens, int tags) => (
    anotacoes: itens.length,
    tags: tags,
    capitulos: {for (final i in itens) i.capitulo}.length,
    recentes: List.unmodifiable(itens.take(kRecentes)),
  );

  Future<Result<void>> _carregar() async {
    notifyListeners();

    final result = await minhasAnotacoesUseCase.carregar();
    switch (result) {
      case Ok<MinhasAnotacoes>(value: final value):
        _resumo = resumir(value.itens, value.tags.length);
        notifyListeners();
        return const Result.ok(null);
      case Error<MinhasAnotacoes>(error: final error):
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
