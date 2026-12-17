import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../dashboard_cards.dart';
import '../dashboard_personalizar_viewmodel.dart';

/// Escolha dos cards da Dashboard (em [DialogSheet]): cada card com a caixa para mostrar ou esconder e a alça para
/// arrastar e mudar a ordem; "Restaurar o padrão" volta a todos, na ordem padrão. Salvar grava tudo de uma vez e só
/// fecha quando der certo (o erro aparece no próprio formulário).
class DashboardPersonalizarForm extends StatefulWidget {
  const DashboardPersonalizarForm({super.key, required this.viewModel});

  final DashboardPersonalizarViewmodel viewModel;

  /// Abre o formulário a partir da escolha gravada; completa com `true` se salvou.
  static Future<bool> show(BuildContext context, DashboardPersonalizarViewmodel viewModel) async {
    viewModel.editar();
    return await DialogSheet.show<bool>(
          context,
          titulo: AppLocalizations.of(context).translate('dashboardPersonalizar'),
          isDismissible: false,
          conteudo: DashboardPersonalizarForm(viewModel: viewModel),
        ) ??
        false;
  }

  /// Mensagem (chave de tradução) do erro do comando.
  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  State<DashboardPersonalizarForm> createState() => _DashboardPersonalizarFormState();
}

class _DashboardPersonalizarFormState extends State<DashboardPersonalizarForm> {
  DashboardPersonalizarViewmodel get _vm => widget.viewModel;

  Future<void> _salvar() async {
    await _vm.salvarCommand.execute();
    if (!mounted || !_vm.salvarCommand.completed) return;
    final strings = AppLocalizations.of(context);
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(strings.translate('dashboardSalvo'))));
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.salvarCommand]),
      builder: (context, _) {
        final salvando = _vm.salvarCommand.running;
        final cards = _vm.rascunho;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.translate('dashboardPersonalizarTexto'),
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            // O sheet já rola: a lista ocupa a própria altura e arrasta só pela alça.
            ReorderableListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              onReorderItem: salvando ? (_, _) {} : _vm.mover,
              children: [
                for (final (i, card) in cards.indexed)
                  _LinhaCard(
                    key: ValueKey(card.codigo),
                    indice: i,
                    codigo: card.codigo,
                    visivel: card.visivel,
                    onChanged: salvando ? null : (valor) => _vm.alternar(i, valor),
                  ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: salvando ? null : _vm.restaurarPadrao,
                icon: const Icon(Icons.restart_alt),
                label: Text(strings.translate('dashboardRestaurar')),
              ),
            ),
            if (_vm.salvarCommand.error) ...[
              const SizedBox(height: 4),
              Text(
                strings.translate(DashboardPersonalizarForm.mensagemErro(_vm.salvarCommand.result)),
                style: theme.textTheme.bodyMedium?.copyWith(color: colors.error),
              ),
            ],
            DialogSheet.acoes([
              OutlinedButton(
                onPressed: salvando ? null : () => Navigator.of(context).pop(false),
                child: Text(strings.translate('cancelar')),
              ),
              FilledButton(
                onPressed: salvando ? null : _salvar,
                child: salvando
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(strings.translate('salvar')),
              ),
            ]),
          ],
        );
      },
    );
  }
}

/// Um card na escolha: a caixa (mostrar), o ícone e o título do card e a alça de arrastar. Tocar na linha marca ou
/// desmarca; o card escondido fica apagado.
class _LinhaCard extends StatelessWidget {
  const _LinhaCard({
    super.key,
    required this.indice,
    required this.codigo,
    required this.visivel,
    required this.onChanged,
  });

  final int indice;
  final String codigo;
  final bool visivel;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final titulo = DashboardCards.info[codigo]?.titulo ?? codigo;
    final mudar = onChanged;

    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: mudar == null ? null : () => mudar(!visivel),
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(value: visivel, onChanged: mudar == null ? null : (v) => mudar(v ?? false)),
            Opacity(
              opacity: visivel ? 1 : 0.4,
              child: DashboardCards.icone(codigo, color: colors.primary),
            ),
          ],
        ),
        title: Text(
          strings.translate(titulo),
          style: TextStyle(color: visivel ? colors.onSurface : colors.onSurfaceVariant),
        ),
        trailing: ReorderableDragStartListener(
          index: indice,
          enabled: mudar != null,
          child: Tooltip(
            message: strings.translate('dashboardArrastar'),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(Icons.drag_handle, color: colors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
