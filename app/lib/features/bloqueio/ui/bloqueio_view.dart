import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../use_case/bloqueio_usecase.dart';
import 'bloqueio_viewmodel.dart';

/// Cobre o app (no `builder` do `MaterialApp`, por cima de todas as rotas) enquanto ele estiver bloqueado, e avisa o
/// [BloqueioUseCase] quando o app vai para o fundo e volta. A navegação de baixo continua onde estava: desbloqueado, a
/// pessoa volta à mesma tela.
class BloqueioPortao extends StatefulWidget {
  const BloqueioPortao({
    super.key,
    required this.bloqueioUseCase,
    required this.sair,
    required this.email,
    required this.child,
  });

  final BloqueioUseCase bloqueioUseCase;

  /// Sai da conta (a saída de quem não consegue desbloquear).
  final Future<void> Function() sair;

  /// O e-mail da conta, mostrado na tela de desbloqueio.
  final String? Function() email;

  final Widget child;

  @override
  State<BloqueioPortao> createState() => _BloqueioPortaoState();
}

class _BloqueioPortaoState extends State<BloqueioPortao> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused || AppLifecycleState.hidden:
        widget.bloqueioUseCase.aoSair();
      case AppLifecycleState.resumed:
        widget.bloqueioUseCase.aoVoltar();
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.bloqueioUseCase.bloqueio,
    builder: (context, _) {
      final bloqueado = widget.bloqueioUseCase.bloqueado;
      return Stack(
        children: [
          // por baixo, o app não recebe foco nem é lido pelo leitor de tela
          ExcludeFocus(
            excluding: bloqueado,
            child: ExcludeSemantics(excluding: bloqueado, child: widget.child),
          ),
          if (bloqueado)
            Positioned.fill(
              child: BloqueioView(bloqueioUseCase: widget.bloqueioUseCase, sair: widget.sair, email: widget.email()),
            ),
        ],
      );
    },
  );
}

/// A tela de desbloqueio: o ícone, a conta e "Desbloquear" (pede a biometria já ao aparecer). Fica fora do
/// `Navigator`, então não abre bottom sheets: o erro aparece na própria tela, e "Sair da conta" pergunta ali mesmo.
class BloqueioView extends StatefulWidget {
  const BloqueioView({super.key, required this.bloqueioUseCase, required this.sair, this.email});

  final BloqueioUseCase bloqueioUseCase;
  final Future<void> Function() sair;
  final String? email;

  @override
  State<BloqueioView> createState() => _BloqueioViewState();
}

class _BloqueioViewState extends State<BloqueioView> {
  late final BloqueioViewmodel _vm = BloqueioViewmodel(bloqueioUseCase: widget.bloqueioUseCase, sair: widget.sair);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _desbloquear();
    });
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  void _desbloquear() => _vm.desbloquearCommand.execute(AppLocalizations.of(context).translate('biometriaMotivo'));

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: ListenableBuilder(
                listenable: Listenable.merge([_vm, _vm.desbloquearCommand, _vm.sairCommand]),
                builder: (context, _) {
                  final command = _vm.desbloquearCommand;
                  final erro = _vm.erro;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: colors.primaryContainer,
                            borderRadius: BorderRadius.circular(22),
                          ),
                          child: Icon(Icons.lock_outline_rounded, size: 40, color: colors.onPrimaryContainer),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        strings.translate('bloqueioTitulo'),
                        style: theme.textTheme.headlineSmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        strings.translate('bloqueioDescricao'),
                        style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                        textAlign: TextAlign.center,
                      ),
                      if (widget.email != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          widget.email!,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 32),
                      FilledButton.icon(
                        onPressed: command.running ? null : _desbloquear,
                        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                        icon: const Icon(Icons.fingerprint_rounded),
                        label: Text(strings.translate('bloqueioDesbloquear')),
                      ),
                      if (erro != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          strings.translate(erro),
                          key: const ValueKey('bloqueioErro'),
                          style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (!_vm.confirmandoSaida)
                        TextButton.icon(
                          onPressed: _vm.pedirSaida,
                          icon: const Icon(Icons.logout_rounded),
                          label: Text(strings.translate('bloqueioSair')),
                        )
                      else
                        _ConfirmarSaida(viewModel: _vm),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Sair da conta?" na própria tela de desbloqueio, com Cancelar e Sair.
class _ConfirmarSaida extends StatelessWidget {
  const _ConfirmarSaida({required this.viewModel});

  final BloqueioViewmodel viewModel;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final saindo = viewModel.sairCommand.running;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(strings.translate('desejaSairAplicacao'), style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              strings.translate('bloqueioSairDescricao'),
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: saindo ? null : viewModel.cancelarSaida,
                  child: Text(strings.translate('cancelar')),
                ),
                FilledButton(
                  onPressed: saindo ? null : viewModel.sairCommand.execute,
                  style: FilledButton.styleFrom(backgroundColor: colors.error, foregroundColor: colors.onError),
                  child: Text(strings.translate('sair')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
