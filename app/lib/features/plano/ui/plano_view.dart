import 'dart:async';

import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../../../l10n/app_localizations.dart';
import '../use_case/plano_usecase.dart';
import 'plano_viewmodel.dart';
import 'widgets/plano_widgets.dart';

/// Tela de plano. Sem comunidade, "Meu plano" (menu App, Configurações e o aviso de limite): o plano do usuário e o
/// uso de cada recurso, o Premium à venda com o preço da loja do aparelho, restaurar as compras e gerenciar a
/// assinatura na loja. Com comunidade, "Plano da comunidade" (menu da comunidade em "Minhas comunidades" e o aviso
/// de limite de membros e liderança): o mesmo para o plano da comunidade, cobrado à parte; só quem a criou assina.
class PlanoView extends StatefulWidget {
  const PlanoView({super.key, required this.viewModel});

  final PlanoViewmodel viewModel;

  @override
  State<PlanoView> createState() => _PlanoViewState();
}

class _PlanoViewState extends State<PlanoView> {
  PlanoViewmodel get _vm => widget.viewModel;
  StreamSubscription<EventoCompra>? _eventos;

  @override
  void initState() {
    super.initState();
    _eventos = _vm.eventos.listen(_aoEvento);
  }

  @override
  void dispose() {
    unawaited(_eventos?.cancel());
    _vm.dispose();
    super.dispose();
  }

  void _aoEvento(EventoCompra evento) {
    if (!mounted) return;
    switch (evento) {
      // a confirmação aparece na tela do plano que mudou (do usuário ou desta comunidade)
      case CompraConfirmada(:final restaurada, :final vigente) when vigente.comuId == _vm.comuId:
        _mensagem(restaurada ? 'assinaturaRestaurada' : 'assinaturaAtivada');
      case CompraConfirmada():
        break;
      case CompraPendente():
        _mensagem('compraPendente');
      case CompraRecusada(:final chave):
        _erro(chave);
    }
  }

  Future<void> _comprar(OpcaoAssinatura opcao) async {
    await _vm.comprarCommand.execute(opcao);
    final result = _vm.comprarCommand.result;
    _vm.comprarCommand.clearResult();
    if (mounted && result is Error) _erro(_chave(result));
  }

  Future<void> _restaurar() async {
    await _vm.restaurarCommand.execute();
    final result = _vm.restaurarCommand.result;
    _vm.restaurarCommand.clearResult();
    if (!mounted || result == null) return;
    if (result is Error) {
      _erro(_chave(result));
    } else {
      _mensagem('restaurarComprasProcurando');
    }
  }

  static String _chave(Result result) => switch (result) {
    Error(error: HandledException(:final message)) => message,
    Error(error: HttpServiceException(message: final message?)) => message,
    _ => kDefaultAppError,
  };

  void _mensagem(String chave) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(chave))));
  }

  void _erro(String chave) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('error'),
        titleButtonPrimary: strings.translate('ok'),
        isDismissible: false,
        description: strings.translate(chave),
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    const secao = EdgeInsets.fromLTRB(AppSpacing.xs, AppSpacing.lg, AppSpacing.xs, AppSpacing.sm);
    final aviso = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    return Scaffold(
      appBar: AppBar(title: Text(strings.translate(_vm.daComunidade ? 'planoDaComunidade' : 'meuPlano'))),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: Listenable.merge([_vm, _vm.carregarCommand, _vm.comprarCommand, _vm.restaurarCommand]),
          builder: (context, _) {
            final vigente = _vm.vigente;
            if (vigente == null) {
              return _vm.carregarCommand.running
                  ? const Center(child: CircularProgressIndicator())
                  : PlanoErro(onTentar: _vm.carregarCommand.execute);
            }
            final ocupado = _vm.comprarCommand.running || _vm.restaurarCommand.running;
            return RefreshIndicator(
              onRefresh: _vm.carregarCommand.execute,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.md, AppSpacing.md, AppSpacing.lg),
                children: [
                  PlanoAtualCard(
                    vigente: vigente,
                    onGerenciar: vigente.assinaturaNaLoja && _vm.podeAssinar ? _vm.gerenciar : null,
                  ),
                  _Titulo(texto: strings.translate('planoUso'), padding: secao),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        children: [for (final recurso in _vm.recursos) PlanoUsoLinha(limite: vigente.limite(recurso))],
                      ),
                    ),
                  ),
                  for (final plano in _vm.planosPagos) ...[
                    _Titulo(texto: strings.translate(plano.chaveNome), padding: secao),
                    PlanoOfertaCard(
                      plano: plano,
                      opcoes: _vm.podeComprar ? _vm.opcoes(plano) : const [],
                      atual: plano.codigo == vigente.codigo,
                      onComprar: ocupado ? null : _comprar,
                    ),
                  ],
                  if (!_vm.podeAssinar)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(strings.translate('planoComunidadeSoDono'), style: aviso),
                    )
                  else if (vigente.gratis && !_vm.lojaDisponivel && !_vm.carregarCommand.running)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(strings.translate('lojaIndisponivelAqui'), style: aviso),
                    ),
                  if (_vm.daComunidade && _vm.podeAssinar)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.md),
                      child: Text(strings.translate('planoComunidadeAviso'), style: aviso),
                    ),
                  if (_vm.podeAssinar) ...[
                    const SizedBox(height: AppSpacing.md),
                    Center(
                      child: TextButton.icon(
                        onPressed: ocupado ? null : _restaurar,
                        icon: const Icon(Icons.restore_rounded),
                        label: Text(strings.translate('restaurarCompras')),
                      ),
                    ),
                    Text(strings.translate('planoRenovacaoAviso'), textAlign: TextAlign.center, style: aviso),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo({required this.texto, required this.padding});

  final String texto;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Text(texto, style: Theme.of(context).textTheme.titleMedium),
  );
}
