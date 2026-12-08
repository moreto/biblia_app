import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:flutter/material.dart';

import '../../../config/anotacao_leitura.dart';
import '../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../use_case/minhas_anotacoes_usecase.dart';

/// Estado da tela "Minhas anotações".
///
/// Ao ser criado executa [carregarCommand] (sincroniza e lista as anotações do aparelho). [selecionarTag] e
/// [buscar] só filtram a lista, sem nova consulta. [excluirCommand] tira a anotação e recarrega a lista.
class MinhasAnotacoesViewmodel extends ChangeNotifier {
  MinhasAnotacoesViewmodel({required this.minhasAnotacoesUseCase}) {
    Log.print(super.runtimeType);
    carregarCommand.execute();
  }

  final MinhasAnotacoesUseCase minhasAnotacoesUseCase;

  late final Command0<void> carregarCommand = Command0(_carregar);
  late final Command1<void, AnotacaoItem> excluirCommand = Command1(_excluir);

  /// Todas as anotações; nulo até o primeiro carregamento concluir.
  List<AnotacaoItem>? _itens;
  List<AnotacaoItem>? get itens => _itens;

  List<TagLeitura> _tags = const [];
  List<TagLeitura> get tags => _tags;

  String? _tagId;

  /// Tag do filtro; nula mostra todas.
  String? get tagId => _tagId;

  String _texto = '';
  String get texto => _texto;

  /// Anotações do filtro atual.
  List<AnotacaoItem> get filtradas =>
      minhasAnotacoesUseCase.filtrar(_itens ?? const [], _tags, tagId: _tagId, texto: _texto);

  List<TagLeitura> tagsDe(AnotacaoItem item) => minhasAnotacoesUseCase.tagsDe(item, _tags);

  int quantidade(String tagId) => minhasAnotacoesUseCase.quantidade(_itens ?? const [], tagId);

  LeituraDestino destino(AnotacaoItem item) => minhasAnotacoesUseCase.destino(item);

  void selecionarTag(String? tagId) {
    if (tagId == _tagId) return;
    _tagId = tagId;
    notifyListeners();
  }

  void buscar(String texto) {
    if (texto == _texto) return;
    _texto = texto;
    notifyListeners();
  }

  Future<Result<void>> _carregar() async {
    notifyListeners();
    final result = await minhasAnotacoesUseCase.carregar();
    switch (result) {
      case Ok<MinhasAnotacoes>(value: final value):
        _itens = value.itens;
        _tags = value.tags;
        if (_tagId != null && !_tags.any((t) => t.id == _tagId)) _tagId = null;
        notifyListeners();
        return const Result.ok(null);
      case Error<MinhasAnotacoes>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _excluir(AnotacaoItem item) async {
    final result = await minhasAnotacoesUseCase.excluir(item);
    if (result is Ok) {
      _itens = [
        for (final i in _itens ?? const <AnotacaoItem>[])
          if (i.anotacao.id != item.anotacao.id || i.capitulo != item.capitulo) i,
      ];
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    excluirCommand.dispose();
    super.dispose();
  }
}
