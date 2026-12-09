import 'package:app/config/command.dart';
import 'package:commons/commons.dart';
import 'package:flutter/material.dart';

import '../../../../data/model/biblia/livro_model.dart';
import '../../../../data/model/biblia/versao_model.dart';
import '../../../../data/model/biblia/versiculo_texto_model.dart';
import '../../biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../use_case/busca_biblia_usecase.dart';

/// Estado da tela "Buscar na Bíblia".
///
/// Ao ser criado executa [carregarCommand] (versões e livros). [buscarCommand] faz uma nova busca com o texto, a
/// versão e o livro atuais; [maisCommand] traz a próxima página. Trocar a versão ([selecionarVersao], que também a
/// salva para a leitura) ou o livro ([selecionarLivro]) refaz a busca, se já houver uma.
class BuscaBibliaViewmodel extends ChangeNotifier {
  BuscaBibliaViewmodel({required this.buscaBibliaUseCase}) {
    Log.print(super.runtimeType);
    carregarCommand.execute();
  }

  final BuscaBibliaUseCase buscaBibliaUseCase;

  late final Command0<void> carregarCommand = Command0(_carregar);
  late final Command1<void, String> buscarCommand = Command1(_buscar);
  late final Command0<void> maisCommand = Command0(_mais);

  List<VersaoModel> _versoes = const [];
  List<VersaoModel> get versoes => _versoes;

  VersaoModel? _versao;
  VersaoModel? get versao => _versao;

  List<LivroModel> _livros = const [];
  List<LivroModel> get livros => _livros;

  int? _livrId;

  /// Livro do filtro; nulo busca na Bíblia toda.
  int? get livrId => _livrId;

  /// Texto da última busca feita; vazio antes da primeira.
  String _texto = '';
  String get texto => _texto;

  /// Resultados da última busca; nulo antes da primeira.
  List<VersiculoTextoModel>? _resultados;
  List<VersiculoTextoModel>? get resultados => _resultados;

  bool _temMais = false;
  bool get temMais => _temMais;

  bool textoValido(String texto) => buscaBibliaUseCase.textoValido(texto);

  List<({String texto, bool destaque})> trechos(VersiculoTextoModel versiculo) =>
      buscaBibliaUseCase.trechos(versiculo.versTexto, _texto);

  /// Ponto da leitura do versículo, na versão da busca; nulo antes de haver versão.
  LeituraDestino? destino(VersiculoTextoModel versiculo) {
    final versao = _versao;
    return versao == null ? null : buscaBibliaUseCase.destino(versao.versaId, versiculo);
  }

  void selecionarVersao(VersaoModel versao) {
    if (versao.versaId == _versao?.versaId) return;
    _versao = versao;
    buscaBibliaUseCase.salvarVersao(versao);
    _refazer();
  }

  void selecionarLivro(int? livrId) {
    if (livrId == _livrId) return;
    _livrId = livrId;
    _refazer();
  }

  void _refazer() {
    notifyListeners();
    if (_texto.isNotEmpty) buscarCommand.execute(_texto);
  }

  Future<Result<void>> _carregar() async {
    notifyListeners();
    final versoes = await buscaBibliaUseCase.versoes();
    switch (versoes) {
      case Ok<List<VersaoModel>>(value: final value):
        _versoes = value;
        _versao ??= buscaBibliaUseCase.versaoInicial(value);
      case Error<List<VersaoModel>>(error: final error):
        Log.print(error.toString(), name: kApp, title: 'Erro');
        notifyListeners();
        return Result.error(error);
    }
    if (await buscaBibliaUseCase.livros() case Ok<List<LivroModel>>(value: final value)) _livros = value;
    notifyListeners();
    return _versao == null ? Result.error(HandledException(message: 'nenhumaVersaoDisponivel')) : const Result.ok(null);
  }

  Future<Result<void>> _buscar(String texto) async {
    final versao = _versao;
    if (versao == null) return Result.error(HandledException(message: 'nenhumaVersaoDisponivel'));
    notifyListeners();
    final result = await buscaBibliaUseCase.buscar(versao.versaId, texto, livrId: _livrId);
    switch (result) {
      case Ok<PaginaBusca>(value: final pagina):
        _texto = texto.trim();
        _resultados = pagina.versiculos;
        _temMais = pagina.temMais;
        notifyListeners();
        return const Result.ok(null);
      case Error<PaginaBusca>(error: final error):
        notifyListeners();
        return Result.error(error);
    }
  }

  Future<Result<void>> _mais() async {
    final versao = _versao;
    final atuais = _resultados;
    if (versao == null || atuais == null || !_temMais) return const Result.ok(null);
    notifyListeners();
    final result = await buscaBibliaUseCase.buscar(versao.versaId, _texto, livrId: _livrId, offset: atuais.length);
    switch (result) {
      case Ok<PaginaBusca>(value: final pagina):
        _resultados = List.unmodifiable([...atuais, ...pagina.versiculos]);
        _temMais = pagina.temMais;
        notifyListeners();
        return const Result.ok(null);
      case Error<PaginaBusca>(error: final error):
        notifyListeners();
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    carregarCommand.dispose();
    buscarCommand.dispose();
    maisCommand.dispose();
    super.dispose();
  }
}
