import 'package:app/config/dialog_sheet.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import 'denuncia_viewmodel.dart';

/// Folha "Denunciar": o usuário escolhe o motivo ([DenunciaMotivo], chave [DenunciaMotivo.chave]) e, se quiser,
/// escreve um detalhe (até [DenunciaViewmodel.detalheMax]). Erros (motivo ausente, detalhe longo, denúncia repetida,
/// conteúdo próprio ou removido) aparecem na própria folha. Ao enviar, fecha devolvendo `true`; quem abriu mostra o
/// aviso `denunciaEnviada` ([avisarEnviada]).
///
/// Use [botao] para o ícone de denúncia ([icone]) ao lado do conteúdo de outro usuário.
class DenunciaSheet extends StatefulWidget {
  const DenunciaSheet({super.key, required this.viewModel});

  final DenunciaViewmodel viewModel;

  /// Ícone de denúncia (em [IconsMap.mdiIcons]).
  static const icone = 'flag-outline';

  /// Abre a folha para denunciar [tipo] [refId]; devolve `true` se a denúncia foi enviada.
  static Future<bool> show(
    BuildContext context, {
    required DenunciaViewmodel viewModel,
    required ModeracaoTipo tipo,
    required int refId,
  }) async {
    viewModel.abrir(tipo, refId);
    final enviada = await DialogSheet.show<bool>(
      context,
      titulo: AppLocalizations.of(context).translate('denunciar'),
      conteudo: DenunciaSheet(viewModel: viewModel),
      isDismissible: false,
    );
    return enviada == true;
  }

  /// Abre a folha e, se a denúncia for enviada, mostra o aviso `denunciaEnviada`.
  static Future<void> denunciar(
    BuildContext context, {
    required DenunciaViewmodel viewModel,
    required ModeracaoTipo tipo,
    required int refId,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final texto = AppLocalizations.of(context).translate('denunciaEnviada');
    if (await show(context, viewModel: viewModel, tipo: tipo, refId: refId)) {
      messenger?.showSnackBar(SnackBar(content: Text(texto), behavior: SnackBarBehavior.floating));
    }
  }

  /// Botão (ícone com dica `denunciar`) que abre [denunciar].
  static Widget botao(
    BuildContext context, {
    required DenunciaViewmodel viewModel,
    required ModeracaoTipo tipo,
    required int refId,
    Color? color,
  }) => IconButton(
    key: Key('denunciar_${tipo.valor}_$refId'),
    tooltip: AppLocalizations.of(context).translate('denunciar'),
    onPressed: () => denunciar(context, viewModel: viewModel, tipo: tipo, refId: refId),
    icon: Icon(IconsMap.mdiIcons[icone] ?? Icons.flag_outlined, color: color),
  );

  /// Mensagem (chave de tradução) do erro do envio.
  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  State<DenunciaSheet> createState() => _DenunciaSheetState();
}

class _DenunciaSheetState extends State<DenunciaSheet> {
  final _detalhe = TextEditingController();

  DenunciaViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.enviarCommand.addListener(_onEnviar);
  }

  @override
  void dispose() {
    _vm.enviarCommand.removeListener(_onEnviar);
    _detalhe.dispose();
    super.dispose();
  }

  void _onEnviar() {
    if (_vm.enviarCommand.completed && mounted) {
      _vm.enviarCommand.clearResult();
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.enviarCommand]),
      builder: (context, _) {
        final command = _vm.enviarCommand;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.translate('denunciaExplicacao'), style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 12),
            Text(strings.translate('motivo'), style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final motivo in _vm.motivos)
                  ChoiceChip(
                    key: Key('denunciaMotivo_${motivo.valor}'),
                    label: Text(strings.translate(motivo.chave)),
                    selected: _vm.motivo == motivo,
                    onSelected: command.running ? null : (_) => _vm.escolherMotivo(motivo),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('denunciaDetalhe'),
              controller: _detalhe,
              enabled: !command.running,
              maxLength: _vm.detalheMax,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: strings.translate('detalheOpcional'),
                border: const OutlineInputBorder(),
              ),
            ),
            if (command.error)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  strings.translate(DenunciaSheet.mensagemErro(command.result)),
                  key: const Key('denunciaErro'),
                  style: TextStyle(color: scheme.error),
                ),
              ),
            DialogSheet.acoes([
              OutlinedButton(
                onPressed: command.running ? null : () => Navigator.of(context).pop(false),
                child: Text(strings.translate('cancelar')),
              ),
              FilledButton(
                key: const Key('denunciaEnviar'),
                onPressed: command.running ? null : () => command.execute(_detalhe.text),
                child: command.running
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(strings.translate('denunciar')),
              ),
            ]),
          ],
        );
      },
    );
  }
}
