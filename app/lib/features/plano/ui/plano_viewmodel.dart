import 'dart:async';

import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';

import '../../../config/command.dart';
import '../../../data/model/plano/plano_model.dart';
import '../use_case/plano_usecase.dart';

/// Abre um link fora do app (a página de assinaturas da loja). Injetável nos testes.
typedef AbrirLinkPlano = Future<void> Function(String url);

/// Tela de plano: o plano vigente e o uso de cada recurso, os planos à venda com o preço da loja, a compra, restaurar
/// as compras e gerenciar a assinatura na loja. Sem [comuId], "Meu plano" (o plano do usuário, guardado no
/// [PlanoUseCase]); com [comuId], o plano da comunidade (cobrado à parte; só quem a criou assina). Carrega ao ser
/// criado e acompanha as compras que a loja avisa (pelo [PlanoUseCase], um só para o app).
class PlanoViewmodel extends ChangeNotifier {
  PlanoViewmodel({required this.planoUseCase, required this.abrirLink, this.comuId}) {
    planoUseCase.addListener(notifyListeners);
    _eventos = planoUseCase.eventos.listen(_aoEvento);
    unawaited(carregarCommand.execute());
  }

  final PlanoUseCase planoUseCase;
  final AbrirLinkPlano abrirLink;

  /// A comunidade do plano; nulo no plano do usuário.
  final int? comuId;

  late final Command0<void> carregarCommand = Command0(_carregar);
  late final Command1<void, OpcaoAssinatura> comprarCommand = Command1(
    (opcao) => planoUseCase.comprar(opcao, para: daComunidade ? _vigenteComunidade : null),
  );
  late final Command0<void> restaurarCommand = Command0(planoUseCase.restaurar);

  StreamSubscription<EventoCompra>? _eventos;
  Vitrine? _vitrine;
  PlanoVigenteModel? _vigenteComunidade;

  /// É o plano de uma comunidade.
  bool get daComunidade => comuId != null;

  /// O plano de agora (nulo até carregar).
  PlanoVigenteModel? get vigente => daComunidade ? _vigenteComunidade : planoUseCase.vigente;

  /// Os recursos mostrados no uso do plano.
  List<String> get recursos => daComunidade ? kPlanoRecursosComunidade : kPlanoRecursosUsuario;

  /// Os planos à venda (fora o grátis), com as opções de compra de cada um.
  List<PlanoModel> get planosPagos => _vitrine?.planos.where((p) => !p.padrao).toList() ?? const [];

  /// As opções de compra do [plano] (mensal antes do anual).
  List<OpcaoAssinatura> opcoes(PlanoModel plano) =>
      _vitrine?.opcoes.where((o) => o.plano.planId == plano.planId).toList() ?? const [];

  /// A loja do aparelho vende os planos (senão, a tela explica).
  bool get lojaDisponivel => _vitrine?.lojaDisponivel ?? false;

  /// Só quem criou a comunidade assina o plano dela (no plano do usuário, sempre).
  bool get podeAssinar => !daComunidade || (vigente?.dono ?? false);

  /// Dá para comprar: no plano grátis do tipo (quem já assina ou foi concedido não compra de novo) e com permissão.
  bool get podeComprar => (vigente?.gratis ?? false) && podeAssinar && lojaDisponivel;

  /// O que aconteceu com as compras avisadas pela loja.
  Stream<EventoCompra> get eventos => planoUseCase.eventos;

  Future<Result<void>> _carregar() async {
    final tipo = daComunidade ? kPlanoTipoComunidade : kPlanoTipoUsuario;
    final resultados = await Future.wait<Result<Object>>([
      if (daComunidade) planoUseCase.carregarComunidade(comuId!) else planoUseCase.carregarVigente(),
      planoUseCase.vitrine(tipo),
    ]);
    if (resultados[0] case Ok(:final value) when daComunidade) _vigenteComunidade = value as PlanoVigenteModel;
    if (resultados[1] case Ok(:final value)) _vitrine = value as Vitrine;
    notifyListeners();
    for (final r in resultados) {
      if (r case Error(:final error)) return Result.error(error);
    }
    return const Result.ok(null);
  }

  /// A compra confirmada do plano desta comunidade muda o plano mostrado (o do usuário muda pelo use case).
  void _aoEvento(EventoCompra evento) {
    if (evento case CompraConfirmada(:final vigente) when daComunidade && vigente.comuId == comuId) {
      _vigenteComunidade = vigente;
      notifyListeners();
    }
  }

  /// Abre a página de assinaturas da loja em que se assinou (cancelar, trocar o período, pagamento).
  Future<void> gerenciar() =>
      abrirLink(vigente?.loja == kPlanoLojaApple ? kPlanoGerenciarApple : kPlanoGerenciarGoogle);

  @override
  void dispose() {
    unawaited(_eventos?.cancel());
    planoUseCase.removeListener(notifyListeners);
    carregarCommand.dispose();
    comprarCommand.dispose();
    restaurarCommand.dispose();
    super.dispose();
  }
}
