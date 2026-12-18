import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/versiculo/versiculo_model.dart';
import '../../../../../data/model/versiculo/versiculo_reacao_model.dart';
import '../../versiculo_reacao/use_case/versiculo_reacao_usecase.dart';
import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../use_case/versiculo_usecase.dart';

/// Estado do card de versículo da dashboard: carrega um versículo ao ser criado e sorteia outro a cada
/// `aleatorioCommand.execute()`. Junto com cada versículo carrega a reação de leitura do usuário, que
/// `lidoCommand.execute(comentario)` marca (com o comentário opcional) ou desmarca.
///
/// Sem [versiculoReacaoUseCase] (home, antes do login) o card só sorteia: a reação não é consultada e
/// [permiteLido] é falso.
class VersiculoViewmodel extends ChangeNotifier {
  VersiculoViewmodel({required this.versiculoUseCase, this.versiculoReacaoUseCase}) {
    aleatorioCommand.execute();
  }

  final VersiculoUseCase versiculoUseCase;
  final VersiculoReacaoUseCase? versiculoReacaoUseCase;

  /// O card mostra a reação de leitura (botão "lido" e comentário); falso sem [versiculoReacaoUseCase].
  bool get permiteLido => versiculoReacaoUseCase != null;

  /// O card mostra "Compartilhar" (só com o compartilhamento do sistema).
  bool get permiteCompartilhar => versiculoUseCase.compartilhamentoDisponivel;

  /// Referência do versículo no sheet de compartilhar.
  String referencia(VersiculoModel versiculo) => VersiculoUseCase.referencia(versiculo);

  /// Destino da leitura ao tocar no versículo (na versão selecionada na leitura).
  LeituraDestino destino(VersiculoModel versiculo) => VersiculoUseCase.destino(versiculo);

  Future<void> compartilhar(VersiculoModel versiculo, {String? mensagem}) =>
      versiculoUseCase.compartilhar(versiculo, mensagem: mensagem);

  late final Command0<VersiculoModel> aleatorioCommand = Command0(_aleatorio);

  /// Argumento: comentário digitado ao marcar como lido; ignorado ao desmarcar.
  late final Command1<VersiculoReacaoModel, String?> lidoCommand = Command1(_alternarLido);

  /// Último versículo carregado; continua visível enquanto outro é sorteado ou se o novo sorteio falhar.
  VersiculoModel? _versiculo;
  VersiculoModel? get versiculo => _versiculo;

  /// Reação do usuário ao [versiculo]; nula se ele ainda não reagiu ou se a consulta falhou.
  VersiculoReacaoModel? _reacao;
  VersiculoReacaoModel? get reacao => _reacao;

  bool get lido => _reacao?.vreaLido ?? false;

  /// Trocas de idioma do app: o resultado de um sorteio pedido antes da última é descartado.
  int _trocasIdioma = 0;

  /// O idioma do app mudou: tira do card o versículo do idioma anterior e sorteia outro no novo.
  Future<void> idiomaAlterado() async {
    _trocasIdioma++;
    _versiculo = null;
    _reacao = null;
    notifyListeners();
    // Com um sorteio em andamento, é ele que sorteia de novo (ver [_aleatorio]).
    await aleatorioCommand.execute();
  }

  Future<Result<VersiculoModel>> _aleatorio() async {
    notifyListeners();

    Result<VersiculoModel> result;
    int troca;
    do {
      troca = _trocasIdioma;
      result = await versiculoUseCase.aleatorio();
    } while (troca != _trocasIdioma);
    switch (result) {
      case Ok<VersiculoModel>(value: final versiculo):
        final reacao = await _minhaReacao(versiculo.versId);
        // O idioma mudou enquanto a reação era consultada: sorteia de novo.
        if (troca != _trocasIdioma) return _aleatorio();
        _reacao = reacao;
        _versiculo = versiculo;
      case Error<VersiculoModel>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }

  /// A reação acompanha o versículo; se a consulta falhar o card mostra o versículo como não lido. Sem
  /// [versiculoReacaoUseCase] não consulta.
  Future<VersiculoReacaoModel?> _minhaReacao(int versId) async {
    final useCase = versiculoReacaoUseCase;
    if (useCase == null) return null;

    final reacao = await useCase.minhaReacao(versId);
    switch (reacao) {
      case Ok<VersiculoReacaoModel?>(value: final value):
        return value;
      case Error<VersiculoReacaoModel?>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        return null;
    }
  }

  Future<Result<VersiculoReacaoModel>> _alternarLido(String? comentario) async {
    final versiculo = _versiculo;
    final useCase = versiculoReacaoUseCase;
    if (versiculo == null || useCase == null) {
      return Result.error(HandledException(message: 'formatoVersiculoInvalido'));
    }
    notifyListeners();

    final result = await useCase.alternarLido(versiculo.versId, _reacao, comentario: comentario);
    switch (result) {
      case Ok<VersiculoReacaoModel>(value: final reacao):
        // Ignora a resposta se outro versículo foi sorteado enquanto a reação era gravada.
        if (_versiculo?.versId == reacao.versId) {
          _reacao = reacao;
        }
      case Error<VersiculoReacaoModel>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
    }

    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    aleatorioCommand.dispose();
    lidoCommand.dispose();
    super.dispose();
  }
}
