import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import '../use_case/moderacao_fila_usecase.dart';

/// Decisão sobre um item: ocultar ou manter, com observação opcional.
typedef ModeracaoDecisao = ({ModeracaoItemModel item, bool ocultar, String? observacao});

/// Estado da tela "Moderação".
///
/// - [carregarCommand] (executado ao criar) busca a fila da [situacao]; uma atualização que falha mantém a última
///   fila. [selecionarSituacao] troca a situação e recarrega.
/// - [decidirCommand] mantém ou oculta um item pendente; ao concluir, tira o item da fila (ele deixa de ser pendente)
///   e recarrega em segundo plano.
class ModeracaoFilaViewmodel extends ChangeNotifier {
  ModeracaoFilaViewmodel({required this.moderacaoFilaUseCase}) {
    carregarCommand.execute();
  }

  final ModeracaoFilaUseCase moderacaoFilaUseCase;

  late final Command0<List<ModeracaoItemModel>> carregarCommand = Command0(_carregar);
  late final Command1<void, ModeracaoDecisao> decidirCommand = Command1(_decidir);

  List<ModeracaoItemModel>? _fila;
  ModeracaoStatus _situacao = ModeracaoStatus.pendente;

  /// Itens da [situacao]; nula até o primeiro carregamento concluir.
  List<ModeracaoItemModel>? get fila => _fila;

  ModeracaoStatus get situacao => _situacao;

  int get observacaoMax => ModeracaoFilaUseCase.observacaoMax;

  void selecionarSituacao(ModeracaoStatus situacao) {
    if (situacao == _situacao) return;
    _situacao = situacao;
    _fila = null;
    notifyListeners();
    carregarCommand.execute();
  }

  String? data(DateTime? quando) => ModeracaoFilaUseCase.data(quando);

  String? autor(ModeracaoItemModel item) => ModeracaoFilaUseCase.autor(item);

  String mensagemErro(Exception error) => ModeracaoFilaUseCase.mensagemErro(error);

  Future<Result<List<ModeracaoItemModel>>> _carregar() async {
    final situacao = _situacao;
    final result = await moderacaoFilaUseCase.fila(situacao);
    if (result case Ok(value: final itens) when situacao == _situacao) {
      _fila = itens;
      notifyListeners();
    }
    return result;
  }

  Future<Result<void>> _decidir(ModeracaoDecisao decisao) async {
    final result = await moderacaoFilaUseCase.decidir(
      decisao.item,
      ocultar: decisao.ocultar,
      observacao: decisao.observacao,
    );
    if (result is Ok) {
      _fila = _fila?.where((i) => i.modeId != decisao.item.modeId).toList();
      notifyListeners();
      carregarCommand.execute();
    }
    return result;
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    decidirCommand.dispose();
    super.dispose();
  }
}
