import 'package:app/config/command.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:commons/commons.dart';
import 'package:flutter/material.dart';

import '../use_case/apresentacao_usecase.dart';

/// Estado da apresentação do app: página atual, o tema (escolhido na primeira página) e o comando que a encerra
/// (terminar ou pular).
class ApresentacaoViewmodel extends ChangeNotifier {
  ApresentacaoViewmodel({required this.apresentacaoUseCase}) {
    Log.print(super.runtimeType);
  }

  final ApresentacaoUseCase apresentacaoUseCase;

  /// Grava que a apresentação foi vista; a view navega quando ele termina.
  late final Command0<void> concluirCommand = Command0(apresentacaoUseCase.concluir);

  // Telas e botões fixados ao abrir: não mudam se a sessão mudar com a tela aberta.
  late final List<ApresentacaoSlide> slides = apresentacaoUseCase.slides;
  late final bool mostrarCriarConta = apresentacaoUseCase.mostrarCriarConta;
  late final bool mostrarTema = apresentacaoUseCase.mostrarTema;

  TemaApp get tema => apresentacaoUseCase.tema;

  /// Tema escolhido na primeira página; vale na hora.
  void escolherTema(TemaApp tema) {
    if (tema == this.tema) return;
    apresentacaoUseCase.escolherTema(tema);
    notifyListeners();
  }

  int _pagina = 0;
  int get pagina => _pagina;

  bool get ultima => _pagina == slides.length - 1;

  /// Chamado pela view quando o usuário muda de página (deslizando ou pelos botões).
  void paginaAlterada(int pagina) {
    if (pagina == _pagina) return;
    _pagina = pagina;
    notifyListeners();
  }

  @override
  void dispose() {
    concluirCommand.dispose();
    super.dispose();
  }
}
