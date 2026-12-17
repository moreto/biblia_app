import 'package:material_ui/material_ui.dart';

import '../../comunidade/ui/comunidade_selecao.dart';
import '../../comunidade/use_case/comunidade_usecase.dart';
import 'comunidade_evento_viewmodel.dart';

/// Estado da aba "Eventos" da tela de comunidades: a agenda ([agenda]) da comunidade escolhida, com a mesma seleção
/// das outras abas ([ComunidadeSelecao]).
///
/// - [abrir] (a aba foi aberta ou as comunidades carregaram) escolhe a comunidade da seleção compartilhada ou a
///   primeira; [selecionar] troca (também pelo menu da comunidade em "Minhas comunidades").
/// - Cada troca cria a agenda da comunidade ([criar]) e descarta a anterior; as mudanças da agenda são repassadas
///   (a tela atualiza a pílula e o botão de atualizar).
class ComunidadeEventoAbaViewmodel extends ChangeNotifier {
  ComunidadeEventoAbaViewmodel({required this.criar, required this.abrirLink, ComunidadeSelecao? selecao})
    : _selecao = selecao ?? ComunidadeSelecao();

  /// Cria a agenda da comunidade (id e nome, para o título).
  final ComunidadeEventoViewmodel Function(int comuId, String? nome) criar;

  /// Abre o link de um evento fora do app.
  final Future<void> Function(String url) abrirLink;

  final ComunidadeSelecao _selecao;

  ComunidadeEventoViewmodel? _agenda;

  /// Agenda da comunidade escolhida; nula antes de escolher (ou sem comunidades).
  ComunidadeEventoViewmodel? get agenda => _agenda;

  /// Comunidade pedida antes de as comunidades carregarem.
  int? _pedida;

  /// Escolhe a comunidade entre as [comunidades]: a pedida, a da seleção compartilhada, a atual ou a primeira.
  void abrir(List<ComunidadeResumo> comunidades) {
    final ids = [for (final c in comunidades) ?c.comunidade.comuId];
    if (ids.isEmpty) return;
    final comuId = [_pedida, _selecao.comuId, _agenda?.comuId].firstWhere(ids.contains, orElse: () => ids.first)!;
    _pedida = null;
    final nome = comunidades.firstWhere((c) => c.comunidade.comuId == comuId).comunidade.comuNome;
    selecionar(comuId, nome);
  }

  /// Mostra a agenda da comunidade [comuId] (sem recriar se já for ela).
  void selecionar(int comuId, String? nome) {
    _selecao.comuId = comuId;
    if (_agenda?.comuId == comuId) return;
    final anterior = _agenda;
    anterior?.removeListener(notifyListeners);
    _agenda = criar(comuId, nome)..addListener(notifyListeners);
    notifyListeners();
    // Descarta depois que a aba trocar o painel (que ainda escuta a anterior neste quadro).
    if (anterior != null) WidgetsBinding.instance.addPostFrameCallback((_) => anterior.dispose());
  }

  /// Guarda a comunidade para quando a aba abrir (menu da comunidade antes de carregar).
  void pedir(int comuId) {
    _pedida = comuId;
    _selecao.comuId = comuId;
  }

  @override
  void dispose() {
    _agenda
      ?..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
