import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart' show FotoCache;
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../use_case/comunidade_evento_usecase.dart';

/// Uma data de evento numa lista (tela da agenda e card "Próximos eventos" da Dashboard): o dia em destaque, o
/// título, o período, o local e as marcas (cancelada, remarcada, a resposta do usuário, recorrente, público).
/// Com [mostrarComunidade], o nome da comunidade aparece abaixo do título. Fora do modo [compacto], a imagem de capa
/// do evento ([EventoOcorrenciaModel.capaUrl]) aparece no topo.
class EventoCard extends StatelessWidget {
  const EventoCard({super.key, required this.data, this.onTap, this.mostrarComunidade = false, this.compacto = false});

  final EventoOcorrenciaModel data;
  final VoidCallback? onTap;
  final bool mostrarComunidade;

  /// Sem margem nem contagens (card da Dashboard).
  final bool compacto;

  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      Icon(iconeData(chave, fallback), color: color, size: size);

  static IconData iconeData(String chave, IconData fallback) => IconsMap.mdiIcons[chave] ?? fallback;

  /// Chave de tradução da resposta.
  static String rotuloResposta(String resposta) => switch (resposta) {
    EventoResposta.vou => 'eventoVou',
    EventoResposta.talvez => 'eventoTalvez',
    _ => 'eventoNaoVou',
  };

  /// Texto da repetição de um evento recorrente: os dias, se o evento diário só acontece em alguns ("Seg, Qua").
  static String textoRecorrencia(AppLocalizations strings, ComunidadeEventoModel evento) {
    final dias = evento.diasSemana;
    if (evento.recorrencia == EventoRecorrencia.diaria && dias != null) {
      return [for (final dia in dias) strings.translate(rotuloDiaSemana(dia))].join(', ');
    }
    return strings.translate('eventoRecorrencia${_capital(evento.recorrencia ?? '')}');
  }

  /// Chave de tradução do dia da semana abreviado (1 = segunda a 7 = domingo).
  static String rotuloDiaSemana(int dia) => 'diaSemanaAbrev$dia';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final local = data.localTexto;
    final riscado = data.cancelada ? const TextStyle(decoration: TextDecoration.lineThrough) : null;

    final marcas = <Widget>[
      if (data.cancelada)
        _marca(context, strings.translate('eventoCanceladoMarca'), scheme.errorContainer, scheme.onErrorContainer),
      if (data.remarcada && !data.cancelada)
        _marca(context, strings.translate('eventoRemarcado'), scheme.tertiaryContainer, scheme.onTertiaryContainer),
      if (data.minhaResposta case final resposta?)
        _marca(
          context,
          data.minhaEspera ? strings.translate('eventoListaEspera') : strings.translate(rotuloResposta(resposta)),
          scheme.primaryContainer,
          scheme.onPrimaryContainer,
        ),
      if (data.evento.recorrente)
        _marca(
          context,
          textoRecorrencia(strings, data.evento),
          scheme.surfaceContainerHighest,
          scheme.onSurfaceVariant,
        ),
      if (data.evento.publico)
        _marca(context, strings.translate('eventoPublico'), scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
    ];

    final conteudo = Padding(
      padding: EdgeInsets.all(compacto ? 8 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: data.cancelada ? scheme.surfaceContainerHighest : scheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  strings.translate('mesAbrev${data.inicio.month}').toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(color: scheme.onPrimaryContainer),
                ),
                Text(
                  '${data.inicio.day}',
                  style: theme.textTheme.titleLarge?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.evento.titulo, style: theme.textTheme.titleMedium?.merge(riscado)),
                if (mostrarComunidade && data.comuNome != null)
                  Text(data.comuNome!, style: theme.textTheme.bodySmall?.copyWith(color: scheme.primary)),
                const SizedBox(height: 2),
                Text(
                  ComunidadeEventoUseCase.periodo(data),
                  style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
                if (local != null && local.trim().isNotEmpty)
                  Text(
                    local,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                if (!compacto && marcas.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: marcas),
                ],
                if (compacto && marcas.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Wrap(spacing: 6, runSpacing: 4, children: marcas.take(2).toList()),
                ],
              ],
            ),
          ),
          if (!compacto && !data.cancelada)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                children: [
                  icone('account-check-outline', Icons.how_to_reg_outlined, size: 18, color: scheme.primary),
                  Text('${data.vou}', style: theme.textTheme.labelMedium),
                ],
              ),
            ),
        ],
      ),
    );

    if (compacto) return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12), child: conteudo);
    final capa = data.capaUrl;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: capa == null
            ? conteudo
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  capaImagem(capa, altura: 140, cancelada: data.cancelada),
                  conteudo,
                ],
              ),
      ),
    );
  }

  /// Imagem de capa do evento (cortada para caber em [altura]), com cache em disco; se não carregar, some.
  static Widget capaImagem(String url, {required double altura, bool cancelada = false}) {
    // Image, e não FotoRemota: esta reserva a altura mesmo quando a imagem falha.
    final imagem = Image(
      image: FotoCache.provider(url),
      key: const Key('eventoCapa'),
      height: altura,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const SizedBox.shrink(),
    );
    if (!cancelada) return imagem;
    // data cancelada: a capa em tons de cinza
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0, //
        0, 0, 0, 1, 0,
      ]),
      child: imagem,
    );
  }

  static String _capital(String texto) => texto.isEmpty ? texto : '${texto[0].toUpperCase()}${texto.substring(1)}';

  static Widget _marca(BuildContext context, String texto, Color fundo, Color cor) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(8)),
    child: Text(texto, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cor)),
  );
}
