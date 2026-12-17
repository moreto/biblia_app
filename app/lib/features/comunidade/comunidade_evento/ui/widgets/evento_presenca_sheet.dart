import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../../comunidade/ui/comunidade_view.dart';
import '../../use_case/comunidade_evento_usecase.dart';
import '../comunidade_evento_viewmodel.dart';
import 'evento_card.dart';

/// Presenças de uma data (liderança): as pessoas (membros e quem respondeu), com a resposta, a lista de espera e o
/// check-in. A caixa de cada pessoa marca ou desmarca a presença na hora (`checkinCommand`); o erro aparece em
/// SnackBar e a caixa volta ao estado anterior. No topo, o total de presentes e as contagens das respostas.
class EventoPresencaSheet extends StatefulWidget {
  const EventoPresencaSheet({super.key, required this.viewModel, required this.data});

  final ComunidadeEventoViewmodel viewModel;
  final EventoOcorrenciaModel data;

  static Future<void> show(
    BuildContext context, {
    required ComunidadeEventoViewmodel viewModel,
    required EventoOcorrenciaModel data,
  }) => DialogSheet.show<void>(
    context,
    titulo: AppLocalizations.of(context).translate('eventoPresencas'),
    conteudo: EventoPresencaSheet(viewModel: viewModel, data: data),
    abaixoDaAppBar: true,
  );

  @override
  State<EventoPresencaSheet> createState() => _EventoPresencaSheetState();
}

class _EventoPresencaSheetState extends State<EventoPresencaSheet> {
  ComunidadeEventoViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.checkinCommand.addListener(_onCheckin);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _vm.presencasCommand.execute(widget.data);
    });
  }

  @override
  void dispose() {
    _vm.checkinCommand.removeListener(_onCheckin);
    super.dispose();
  }

  void _onCheckin() {
    final command = _vm.checkinCommand;
    if (!command.error || !mounted) return;
    final mensagem = ComunidadeView.mensagemErro(command.result);
    command.clearResult();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.presencasCommand, _vm.checkinCommand]),
      builder: (context, _) {
        final pessoas = _vm.presencas;
        final carregar = _vm.presencasCommand;
        final Widget corpo;
        if (pessoas == null && carregar.error) {
          corpo = Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              children: [
                Text(strings.translate(ComunidadeView.mensagemErro(carregar.result)), textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => carregar.execute(widget.data),
                  icon: const Icon(Icons.refresh),
                  label: Text(strings.translate('tentarNovamente')),
                ),
              ],
            ),
          );
        } else if (pessoas == null) {
          corpo = const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          );
        } else if (pessoas.isEmpty) {
          corpo = Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text(strings.translate('eventoNinguem'), textAlign: TextAlign.center),
          );
        } else {
          final presentes = pessoas.where((p) => p.presente).length;
          corpo = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${strings.translate('eventoPresentes')}: $presentes / ${pessoas.length}',
                style: theme.textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              for (final pessoa in pessoas) _pessoa(context, strings, pessoa),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.data.evento.titulo, style: theme.textTheme.titleMedium),
            Text(
              ComunidadeEventoUseCase.periodo(widget.data),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            corpo,
            DialogSheet.acoes([
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('fechar'))),
            ]),
          ],
        );
      },
    );
  }

  Widget _pessoa(BuildContext context, AppLocalizations strings, EventoPresencaModel pessoa) {
    final resposta = pessoa.resposta;
    final situacao = resposta == null
        ? strings.translate('eventoSemResposta')
        : pessoa.espera
        ? strings.translate('eventoListaEspera')
        : strings.translate(EventoCard.rotuloResposta(resposta));
    return CheckboxListTile(
      key: ValueKey('presenca${pessoa.usuaId}'),
      contentPadding: EdgeInsets.zero,
      value: pessoa.presente,
      title: Text(pessoa.exibicao),
      subtitle: Text(situacao),
      onChanged: _vm.checkinCommand.running
          ? null
          : (valor) => _vm.checkinCommand.execute((usuaId: pessoa.usuaId, presente: valor ?? false)),
    );
  }
}
