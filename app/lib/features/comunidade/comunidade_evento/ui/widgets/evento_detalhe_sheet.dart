import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart' show FotoView;
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../use_case/comunidade_evento_usecase.dart';
import '../comunidade_evento_viewmodel.dart';
import 'evento_arquivos_secao.dart';
import 'evento_card.dart';

/// Ações do detalhe que a tela executa (abrem outra tela, um formulário, uma confirmação ou algo fora do app).
enum EventoAcao {
  abrirLink,
  adicionarAgenda,
  lembrete,
  compartilhar,
  presencas,
  editar,
  remarcarData,
  cancelarData,
  restaurarData,
  cancelarEvento,
  reativarEvento,
  excluir,
}

/// Detalhe de uma data do evento (no `DialogBottomSheet`):
/// - título, comunidade, período, marcas (cancelada, remarcada, recorrente, público), descrição, local e link (abre
///   fora do app);
/// - presença: contagens (vou, talvez, não vou, espera), vagas restantes e a resposta do usuário (Vou, Talvez,
///   Não vou), enquanto a data não terminou nem foi cancelada (`responderCommand`). Na lista de espera, o aviso;
/// - no aparelho: adicionar à agenda (`.ics`), lembrete ([ComunidadeEventoUseCase.antecedenciaLembrete] antes) e
///   compartilhar;
/// - liderança ([ComunidadeEventoViewmodel.gerencia]): presenças/check-in, editar, remarcar, cancelar ou restaurar a
///   data, cancelar ou reativar o evento e excluir;
/// - arquivos do evento ([EventoArquivosSecao]), com as ações em [onArquivo].
///
/// Depois de cada alteração a lista recarrega e o detalhe mostra a data atualizada ([ComunidadeEventoViewmodel.atual]).
/// As ações vão para [onAcao].
class EventoDetalheSheet extends StatelessWidget {
  const EventoDetalheSheet({
    super.key,
    required this.viewModel,
    required this.data,
    required this.onAcao,
    required this.onArquivo,
  });

  final ComunidadeEventoViewmodel viewModel;
  final EventoOcorrenciaModel data;
  final void Function(EventoAcao acao, EventoOcorrenciaModel data) onAcao;
  final void Function(EventoArquivoAcao acao, EventoArquivoModel arquivo) onArquivo;

  static const iconeAgenda = 'calendar-export';
  static const iconeLembrete = 'bell-outline';
  static const iconeLembreteAtivo = 'bell-ring-outline';
  static const iconeCompartilhar = 'share-variant-outline';
  static const iconePresencas = 'clipboard-check-outline';
  static const iconeEditar = 'calendar-edit';
  static const iconeRemarcar = 'calendar-refresh';
  static const iconeCancelar = 'calendar-remove-outline';
  static const iconeExcluir = 'delete-outline';

  static Future<void> show(
    BuildContext context, {
    required ComunidadeEventoViewmodel viewModel,
    required EventoOcorrenciaModel data,
    required void Function(EventoAcao acao, EventoOcorrenciaModel data) onAcao,
    required void Function(EventoArquivoAcao acao, EventoArquivoModel arquivo) onArquivo,
  }) => DialogSheet.show<void>(
    context,
    titulo: data.evento.titulo,
    conteudo: EventoDetalheSheet(viewModel: viewModel, data: data, onAcao: onAcao, onArquivo: onArquivo),
    abaixoDaAppBar: true,
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([viewModel, viewModel.responderCommand, viewModel.lembreteCommand]),
      builder: (context, _) => _conteudo(context, viewModel.atual(data)),
    );
  }

  Widget _conteudo(BuildContext context, EventoOcorrenciaModel data) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final evento = data.evento;
    final local = data.localTexto;
    final link = evento.link;
    final vagas = data.vagasRestantes;

    Widget linha(String icone, IconData fallback, String texto, {VoidCallback? onTap, bool link = false}) => ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: EventoCard.icone(icone, fallback, color: scheme.primary),
      title: Text(
        texto,
        style: link ? TextStyle(color: scheme.primary, decoration: TextDecoration.underline) : null,
      ),
      onTap: onTap,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.capaUrl case final capa?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: GestureDetector(
                onTap: () => FotoView.abrir(
                  context,
                  capa,
                  titulo: evento.titulo,
                  texto: viewModel.arquivosDe(data.ceveId)?.where((a) => a.capa).firstOrNull?.texto,
                ),
                child: EventoCard.capaImagem(capa, altura: 180, cancelada: data.cancelada),
              ),
            ),
          ),
        if (data.comuNome != null)
          Text(data.comuNome!, style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary)),
        Text(ComunidadeEventoUseCase.periodo(data), style: theme.textTheme.bodyLarge),
        if (data.cancelada)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(strings.translate('eventoCanceladoMarca'), style: TextStyle(color: scheme.error)),
          )
        else if (data.remarcada)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              '${strings.translate('eventoRemarcado')} (${ComunidadeEventoUseCase.dataHora(data.ocorrencia)})',
              style: TextStyle(color: scheme.tertiary),
            ),
          ),
        if (evento.recorrente)
          Text(
            strings.translate(
              'eventoRecorrencia${evento.recorrencia![0].toUpperCase()}${evento.recorrencia!.substring(1)}',
            ),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        if (evento.descricao?.trim().isNotEmpty ?? false) ...[
          const SizedBox(height: 12),
          Text(evento.descricao!.trim()),
        ],
        const SizedBox(height: 8),
        if (local != null && local.trim().isNotEmpty) linha('map-marker-outline', Icons.place_outlined, local),
        if (link != null && link.trim().isNotEmpty)
          linha('link-variant', Icons.link, link, link: true, onTap: () => onAcao(EventoAcao.abrirLink, data)),
        const Divider(height: 24),
        _presenca(context, strings, data, vagas),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: EventoCard.icone(iconeAgenda, Icons.event_available, size: 18),
              label: Text(strings.translate('eventoAdicionarAgenda')),
              onPressed: () => onAcao(EventoAcao.adicionarAgenda, data),
            ),
            if (viewModel.podeLembrar(data) || viewModel.temLembrete(data))
              FilterChip(
                key: const Key('eventoLembrete'),
                avatar: EventoCard.icone(
                  viewModel.temLembrete(data) ? iconeLembreteAtivo : iconeLembrete,
                  Icons.notifications_none,
                  size: 18,
                ),
                showCheckmark: false,
                selected: viewModel.temLembrete(data),
                label: Text(strings.translate('eventoLembrete')),
                onSelected: viewModel.lembreteCommand.running ? null : (_) => onAcao(EventoAcao.lembrete, data),
              ),
            ActionChip(
              avatar: EventoCard.icone(iconeCompartilhar, Icons.share_outlined, size: 18),
              label: Text(strings.translate('compartilhar')),
              onPressed: () => onAcao(EventoAcao.compartilhar, data),
            ),
          ],
        ),
        EventoArquivosSecao(viewModel: viewModel, data: data, onAcao: onArquivo),
        if (viewModel.gerencia) ..._lideranca(context, strings, data),
        DialogSheet.acoes([
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('fechar'))),
        ]),
      ],
    );
  }

  Widget _presenca(BuildContext context, AppLocalizations strings, EventoOcorrenciaModel data, int? vagas) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final responder = viewModel.responderCommand;
    final contagens = [
      '${strings.translate('eventoVou')}: ${data.vou}',
      '${strings.translate('eventoTalvez')}: ${data.talvez}',
      '${strings.translate('eventoNaoVou')}: ${data.naoVou}',
      if (data.espera > 0) '${strings.translate('eventoListaEspera')}: ${data.espera}',
    ].join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(strings.translate('eventoPresenca'), style: theme.textTheme.titleSmall),
        const SizedBox(height: 4),
        Text(contagens, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        if (vagas != null)
          Text(
            '${strings.translate('eventoVagasRestantes')}: $vagas / ${data.evento.vagas}',
            style: theme.textTheme.bodySmall?.copyWith(color: vagas == 0 ? scheme.error : scheme.onSurfaceVariant),
          ),
        if (viewModel.podeResponder(data)) ...[
          const SizedBox(height: 8),
          SegmentedButton<String>(
            key: const Key('eventoResposta'),
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            segments: [
              for (final r in EventoResposta.todas)
                ButtonSegment(value: r, label: Text(strings.translate(EventoCard.rotuloResposta(r)))),
            ],
            selected: {?data.minhaResposta},
            onSelectionChanged: responder.running
                ? null
                : (selecao) {
                    if (selecao.isEmpty) return;
                    responder.execute((data: data, resposta: selecao.first));
                  },
          ),
          if (responder.running) const LinearProgressIndicator(),
          if (data.minhaEspera)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(strings.translate('eventoNaListaEspera'), style: TextStyle(color: scheme.tertiary)),
            ),
        ] else if (data.minhaResposta != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${strings.translate('eventoSuaResposta')}: '
              '${strings.translate(data.minhaEspera ? 'eventoListaEspera' : EventoCard.rotuloResposta(data.minhaResposta!))}',
            ),
          ),
      ],
    );
  }

  List<Widget> _lideranca(BuildContext context, AppLocalizations strings, EventoOcorrenciaModel data) {
    final scheme = Theme.of(context).colorScheme;
    final gravando = viewModel.gravando;
    Widget acao(EventoAcao acao, String icone, IconData fallback, String rotulo, {bool perigo = false}) => ListTile(
      key: ValueKey('eventoAcao${acao.name}'),
      contentPadding: EdgeInsets.zero,
      dense: true,
      enabled: !gravando,
      leading: EventoCard.icone(icone, fallback, color: perigo ? scheme.error : scheme.primary),
      title: Text(strings.translate(rotulo), style: perigo ? TextStyle(color: scheme.error) : null),
      onTap: () => onAcao(acao, data),
    );
    final eventoCancelado = data.evento.cancelado;
    final alterada = data.remarcada || (data.cancelada && !eventoCancelado);
    return [
      const Divider(height: 24),
      Text(strings.translate('eventoLideranca'), style: Theme.of(context).textTheme.titleSmall),
      acao(EventoAcao.presencas, iconePresencas, Icons.fact_check_outlined, 'eventoPresencas'),
      acao(EventoAcao.editar, iconeEditar, Icons.edit_calendar_outlined, 'editarEvento'),
      if (!eventoCancelado) ...[
        if (!data.cancelada) acao(EventoAcao.remarcarData, iconeRemarcar, Icons.update, 'eventoRemarcarData'),
        if (data.evento.recorrente && !data.cancelada)
          acao(EventoAcao.cancelarData, iconeCancelar, Icons.event_busy_outlined, 'eventoCancelarData', perigo: true),
        if (alterada) acao(EventoAcao.restaurarData, iconeRemarcar, Icons.restore, 'eventoRestaurarData'),
        acao(EventoAcao.cancelarEvento, iconeCancelar, Icons.event_busy_outlined, 'eventoCancelarEvento', perigo: true),
      ] else
        acao(EventoAcao.reativarEvento, iconeRemarcar, Icons.restore, 'eventoReativarEvento'),
      acao(EventoAcao.excluir, iconeExcluir, Icons.delete_outline, 'eventoExcluir', perigo: true),
    ];
  }
}
