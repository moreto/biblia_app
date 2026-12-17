import 'package:app/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../../../comunidade/comunidade/ui/comunidade_view.dart';
import '../../../../comunidade/comunidade_evento/ui/comunidade_evento_view.dart';
import '../../../../comunidade/comunidade_evento/ui/widgets/evento_card.dart';
import 'proximos_eventos_viewmodel.dart';

/// Widget da Dashboard: card "Próximos eventos", com as próximas datas (até 3, em 30 dias) das comunidades do
/// usuário e dos eventos públicos que respondeu.
///
/// - Cada data mostra o dia, o título, a comunidade, o período e a resposta do usuário; tocar abre a agenda da
///   comunidade ([ComunidadeEventoView]) e, ao voltar, o card recarrega.
/// - Sem datas: `nenhumEventoProximo`. Carregando sem lista: progresso. Erro sem lista: mensagem e "Tentar
///   novamente".
class ProximosEventosView extends StatelessWidget {
  const ProximosEventosView({super.key, required this.viewModel});

  final ProximosEventosViewmodel viewModel;

  static const iconeCard = ComunidadeEventoView.icone;

  Future<void> _abrir(BuildContext context, EventoOcorrenciaModel data) async {
    await context.push(ComunidadeEventoView.caminho(data.evento.comuId, data.comuNome));
    viewModel.atualizar();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: viewModel, builder: (context, _) => _card(context));

  Widget _card(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final eventos = viewModel.eventos;
    final command = viewModel.carregarCommand;

    final Widget corpo;
    if (eventos == null && command.error) {
      corpo = Center(
        child: Column(
          children: [
            Text(strings.translate(ComunidadeView.mensagemErro(command.result)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: command.running ? null : command.execute,
              icon: const Icon(Icons.refresh),
              label: Text(strings.translate('tentarNovamente')),
            ),
          ],
        ),
      );
    } else if (eventos == null) {
      corpo = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (eventos.isEmpty) {
      corpo = Text(
        strings.translate('nenhumEventoProximo'),
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      );
    } else {
      corpo = Column(
        children: [
          for (final data in eventos)
            EventoCard(
              key: ValueKey('proximoEvento${data.chave}'),
              data: data,
              compacto: true,
              mostrarComunidade: true,
              onTap: () => _abrir(context, data),
            ),
        ],
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                EventoCard.icone(iconeCard, Icons.event_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.translate('proximosEventos'), style: theme.textTheme.labelLarge)),
              ],
            ),
            const SizedBox(height: 12),
            corpo,
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
