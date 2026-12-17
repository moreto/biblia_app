import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../data/model/biblia/capitulo_lido_model.dart';
import '../../../../../routing/routes.dart';
import '../../../../historico_leitura/ui/historico_leitura_view.dart';
import 'historico_resumo_viewmodel.dart';

/// Widget da dashboard: card com o resumo do histórico de leitura, na versão escolhida pelo usuário.
///
/// - Cabeçalho: ícone e título "Histórico de leitura", a versão e a seta de abrir. Tocar no card abre
///   `Routes.historicoLeitura`.
/// - Com leitura: capítulos concluídos, em andamento e versículos lidos e, se houver, o capítulo para continuar a
///   leitura (com o progresso); tocar nele abre a leitura no capítulo.
/// - Sem leitura: mensagem de histórico vazio.
/// - Carregando sem histórico: indicador de progresso. Erro sem histórico: mensagem traduzida e "Tentar novamente".
/// - Ao voltar do histórico ou da leitura, o resumo é recarregado.
///
/// Os ícones são os da tela do histórico ([HistoricoLeituraView]).
class HistoricoResumoView extends StatelessWidget {
  const HistoricoResumoView({super.key, required this.viewModel});

  final HistoricoResumoViewmodel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: viewModel, builder: (context, child) => _card(context));
  }

  Future<void> _abrir(BuildContext context, String rota) async {
    await context.push(rota);
    viewModel.atualizar();
  }

  void _abrirHistorico(BuildContext context) => _abrir(context, Routes.historicoLeitura);

  void _abrirLeitura(BuildContext context, CapituloLidoModel capitulo) {
    final destino = viewModel.destino(capitulo);
    if (destino == null) return;
    _abrir(context, Uri(path: Routes.bibliaLeitura, queryParameters: destino.toQuery()).toString());
  }

  Widget _card(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final historico = viewModel.historico;
    final command = viewModel.carregarCommand;

    final Widget corpo;
    if (historico == null && command.error) {
      corpo = _erro(context, strings);
    } else if (historico == null) {
      corpo = _carregando();
    } else if (historico.isEmpty) {
      corpo = Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          strings.translate('nenhumaLeituraRegistrada'),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    } else {
      corpo = _conteudo(context, strings);
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirHistorico(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_cabecalho(context, strings), const SizedBox(height: 12), corpo],
          ),
        ),
      ),
    );
  }

  Widget _cabecalho(BuildContext context, AppLocalizations strings) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final versao = viewModel.versao;
    return Row(
      children: [
        HistoricoLeituraView.icone(HistoricoLeituraView.iconeHistorico, Icons.history, color: scheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(strings.translate('historicoLeitura'), style: theme.textTheme.labelLarge)),
        if (versao != null)
          Text(versao.versaCodigo, style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
        HistoricoLeituraView.icone(
          HistoricoLeituraView.iconeAbrir,
          Icons.chevron_right,
          color: scheme.onSurfaceVariant,
        ),
      ],
    );
  }

  Widget _carregando() => const Padding(
    padding: EdgeInsets.symmetric(vertical: 24),
    child: Center(child: CircularProgressIndicator()),
  );

  Widget _erro(BuildContext context, AppLocalizations strings) {
    final command = viewModel.carregarCommand;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Center(
        child: Column(
          children: [
            Text(strings.translate(HistoricoLeituraView.mensagemErro(command.result)), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: command.running ? null : command.execute,
              icon: const Icon(Icons.refresh),
              label: Text(strings.translate('tentarNovamente')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _conteudo(BuildContext context, AppLocalizations strings) {
    final resumo = viewModel.resumo;
    final continuar = viewModel.continuar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _indicador(
              context,
              HistoricoLeituraView.iconeConcluido,
              Icons.check_circle,
              resumo.concluidos,
              strings.translate('capitulosConcluidos'),
            ),
            _indicador(
              context,
              HistoricoLeituraView.iconeEmAndamento,
              Icons.timelapse,
              resumo.emAndamento,
              strings.translate('capitulosEmAndamento'),
            ),
            _indicador(
              context,
              HistoricoLeituraView.iconeVersiculos,
              Icons.checklist,
              resumo.versiculos,
              strings.translate('versiculosLidos'),
            ),
          ],
        ),
        if (continuar != null) ...[const SizedBox(height: 12), _continuar(context, continuar, strings)],
        const SizedBox(height: 8),
      ],
    );
  }

  /// Ícone e valor na mesma linha, rótulo abaixo: mais compacto que o resumo da tela do histórico.
  Widget _indicador(BuildContext context, String icone, IconData fallback, int valor, String rotulo) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              HistoricoLeituraView.icone(icone, fallback, color: scheme.primary, size: 18),
              const SizedBox(width: 4),
              Text('$valor', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          Text(
            rotulo,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _continuar(BuildContext context, CapituloLidoModel capitulo, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: scheme.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrirLeitura(context, capitulo),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          child: Row(
            children: [
              HistoricoLeituraView.icone(
                HistoricoLeituraView.iconeContinuar,
                Icons.auto_stories,
                color: scheme.onPrimaryContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.translate('continuarLeitura'),
                      style: textTheme.labelMedium?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                    Text(
                      '${capitulo.livrNome} ${capitulo.capiNumero}',
                      style: textTheme.titleSmall?.copyWith(
                        color: scheme.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(value: viewModel.fracao(capitulo), borderRadius: BorderRadius.circular(4)),
                    const SizedBox(height: 2),
                    Text(
                      '${capitulo.versLidos}/${capitulo.versTotal} ${strings.translate('versiculosLidos')}',
                      style: textTheme.bodySmall?.copyWith(color: scheme.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
              HistoricoLeituraView.icone(
                HistoricoLeituraView.iconeAbrir,
                Icons.chevron_right,
                color: scheme.onPrimaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
