import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/moderacao/moderacao_model.dart';
import '../moderacao_fila_view.dart';
import '../moderacao_fila_viewmodel.dart';

/// Item da fila aberto ao tocar no card da tela "Moderação" (no `DialogBottomSheet`, [show]): tipo, autor, data,
/// texto inteiro (selecionável), denúncias e termos do filtro.
///
/// - Pendente: observação opcional e as ações "Manter" e "Ocultar" ([ModeracaoFilaViewmodel.decidirCommand]); ao
///   concluir, fecha e mostra `moderacaoDecidida`. Erro aparece na própria folha.
/// - Decidido: situação, data da decisão e observação, sem ações.
class ModeracaoDetalheDialog extends StatefulWidget {
  const ModeracaoDetalheDialog({super.key, required this.viewModel, required this.item});

  final ModeracaoFilaViewmodel viewModel;
  final ModeracaoItemModel item;

  static Future<void> show(
    BuildContext context, {
    required ModeracaoFilaViewmodel viewModel,
    required ModeracaoItemModel item,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final aviso = AppLocalizations.of(context).translate('moderacaoDecidida');
    viewModel.decidirCommand.clearResult();
    final decidido = await DialogSheet.show<bool>(
      context,
      titulo: AppLocalizations.of(context).translate(item.modeTipo?.chave ?? 'moderacaoTipoDesconhecido'),
      conteudo: ModeracaoDetalheDialog(viewModel: viewModel, item: item),
    );
    if (decidido == true) {
      messenger?.showSnackBar(SnackBar(content: Text(aviso), behavior: SnackBarBehavior.floating));
    }
  }

  /// Denúncias (quantidade e motivos) e termos do filtro, como etiquetas. Os termos vêm separados por vírgula; cada
  /// um passa pela tradução (o motivo `dadoPessoalNaoPermitido` é uma chave).
  static Widget sinais(BuildContext context, ModeracaoItemModel item) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final estilo = Theme.of(context).textTheme.labelSmall;
    Widget etiqueta(String chave, IconData fallback, String texto, Color fundo, Color cor) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ModeracaoFilaView.icone(chave, fallback, size: 14, color: cor),
          const SizedBox(width: 4),
          Flexible(
            child: Text(texto, style: estilo?.copyWith(color: cor)),
          ),
        ],
      ),
    );

    final motivos = item.denunciaMotivos.map((m) => strings.translate(m.chave)).join(', ');
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        if (item.modeDenuncias > 0)
          etiqueta(
            ModeracaoFilaView.iconeDenuncias,
            Icons.flag_outlined,
            '${strings.translate('denuncias')}: ${item.modeDenuncias}${motivos.isEmpty ? '' : ' · $motivos'}',
            scheme.errorContainer,
            scheme.onErrorContainer,
          ),
        if (item.modeMotivo != null)
          etiqueta(
            ModeracaoFilaView.iconeFiltro,
            Icons.filter_alt_outlined,
            '${strings.translate('filtroTermos')}: ${item.modeMotivo!.split(', ').map(strings.translate).join(', ')}',
            scheme.tertiaryContainer,
            scheme.onTertiaryContainer,
          ),
      ],
    );
  }

  @override
  State<ModeracaoDetalheDialog> createState() => _ModeracaoDetalheDialogState();
}

class _ModeracaoDetalheDialogState extends State<ModeracaoDetalheDialog> {
  final _observacao = TextEditingController();

  ModeracaoFilaViewmodel get _vm => widget.viewModel;
  ModeracaoItemModel get _item => widget.item;

  @override
  void initState() {
    super.initState();
    _vm.decidirCommand.addListener(_onDecidir);
  }

  @override
  void dispose() {
    _vm.decidirCommand.removeListener(_onDecidir);
    _observacao.dispose();
    super.dispose();
  }

  void _onDecidir() {
    if (_vm.decidirCommand.completed && mounted) {
      _vm.decidirCommand.clearResult();
      Navigator.of(context).pop(true);
    }
  }

  void _decidir(bool ocultar) =>
      _vm.decidirCommand.execute((item: _item, ocultar: ocultar, observacao: _observacao.text));

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final secundario = textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant);
    final autor = _vm.autor(_item);
    final criado = _vm.data(_item.createdAt);
    final decidido = _vm.data(_item.modeDecididoEm);

    return ListenableBuilder(
      listenable: _vm.decidirCommand,
      builder: (context, _) {
        final command = _vm.decidirCommand;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${strings.translate('autor')}: ${autor ?? strings.translate('autorContaExcluida')}',
              style: textTheme.bodyMedium,
            ),
            if (criado != null) Text('${strings.translate('enviadoEm')}: $criado', style: secundario),
            Text(
              '${strings.translate('origem')}: '
              '${strings.translate(_item.doFiltro ? 'moderacaoOrigemFiltro' : 'moderacaoOrigemDenuncia')}',
              style: secundario,
            ),
            const SizedBox(height: 8),
            ModeracaoDetalheDialog.sinais(context, _item),
            const Divider(height: 24),
            SelectableText(_item.modeTexto, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
            const SizedBox(height: 16),
            if (_item.pendente) ...[
              TextField(
                key: const Key('moderacaoObservacao'),
                controller: _observacao,
                enabled: !command.running,
                maxLength: _vm.observacaoMax,
                minLines: 1,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: strings.translate('observacaoOpcional'),
                  border: const OutlineInputBorder(),
                ),
              ),
              if (command.error)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    strings.translate(ModeracaoFilaView.mensagemErro(_vm, command.result)),
                    key: const Key('moderacaoErro'),
                    style: TextStyle(color: scheme.error),
                  ),
                ),
              Text(strings.translate('moderacaoOcultarExplicacao'), style: secundario),
              DialogSheet.acoes([
                OutlinedButton(
                  key: const Key('moderacaoManter'),
                  onPressed: command.running ? null : () => _decidir(false),
                  child: Text(strings.translate('manter')),
                ),
                FilledButton(
                  key: const Key('moderacaoOcultar'),
                  style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
                  onPressed: command.running ? null : () => _decidir(true),
                  child: Text(strings.translate('ocultar')),
                ),
              ]),
            ] else ...[
              Text(
                '${strings.translate('situacao')}: ${strings.translate(_item.modeStatus.chave)}',
                style: textTheme.bodyMedium,
              ),
              if (decidido != null) Text('${strings.translate('decididoEm')}: $decidido', style: secundario),
              if (_item.modeObservacao != null)
                Text('${strings.translate('observacao')}: ${_item.modeObservacao}', style: secundario),
              DialogSheet.acoes([
                TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('fechar'))),
              ]),
            ],
          ],
        );
      },
    );
  }
}
