import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../../routing/routes.dart';
import '../../../../anotacoes/ui/minhas_anotacoes_view.dart';
import '../../../../anotacoes/use_case/minhas_anotacoes_usecase.dart';
import 'anotacoes_resumo_viewmodel.dart';

/// Widget da dashboard: card com o resumo das anotações da leitura (as do aparelho, sincronizadas com a conta).
///
/// - Cabeçalho: ícone e título "Minhas anotações" e a seta de abrir. Tocar no card abre `Routes.minhasAnotacoes`.
/// - Com anotações: total de anotações, de tags e de capítulos anotados e as
///   [AnotacoesResumoViewmodel.kRecentes] mais recentes (livro, capítulo, versão e o começo do texto); tocar numa
///   delas abre a leitura no capítulo, na versão da anotação.
/// - Sem anotações: mensagem de lista vazia.
/// - Carregando sem resumo: indicador de progresso. Erro sem resumo: mensagem traduzida e "Tentar novamente".
/// - Ao voltar da tela de anotações ou da leitura, o resumo é recarregado.
///
/// Os ícones são os da tela de anotações ([MinhasAnotacoesView]).
class AnotacoesResumoView extends StatelessWidget {
  const AnotacoesResumoView({super.key, required this.viewModel});

  final AnotacoesResumoViewmodel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: viewModel, builder: (context, child) => _card(context));
  }

  Future<void> _abrir(BuildContext context, String rota) async {
    await context.push(rota);
    viewModel.atualizar();
  }

  void _abrirLeitura(BuildContext context, AnotacaoItem item) =>
      _abrir(context, Uri(path: Routes.bibliaLeitura, queryParameters: viewModel.destino(item).toQuery()).toString());

  Widget _card(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final resumo = viewModel.resumo;
    final command = viewModel.carregarCommand;

    final Widget corpo;
    if (resumo == null && command.error) {
      corpo = _erro(strings);
    } else if (resumo == null) {
      corpo = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (resumo.anotacoes == 0) {
      corpo = Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          strings.translate('nenhumaAnotacao'),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    } else {
      corpo = _conteudo(context, strings, resumo);
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _abrir(context, Routes.minhasAnotacoes),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MinhasAnotacoesView.icone(
                    MinhasAnotacoesView.iconeAnotacoes,
                    Icons.sticky_note_2_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(strings.translate('minhasAnotacoes'), style: theme.textTheme.labelLarge)),
                  Icon(Icons.chevron_right, color: theme.colorScheme.onSurfaceVariant),
                ],
              ),
              const SizedBox(height: 12),
              corpo,
            ],
          ),
        ),
      ),
    );
  }

  Widget _erro(AppLocalizations strings) {
    final command = viewModel.carregarCommand;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Center(
        child: Column(
          children: [
            Text(strings.translate(MinhasAnotacoesView.mensagemErro(command.result)), textAlign: TextAlign.center),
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

  Widget _conteudo(BuildContext context, AppLocalizations strings, ResumoAnotacoes resumo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _indicador(context, Icons.sticky_note_2_outlined, resumo.anotacoes, strings.translate('anotacoes')),
            _indicador(context, Icons.sell_outlined, resumo.tags, strings.translate('tags')),
            _indicador(context, Icons.menu_book_outlined, resumo.capitulos, strings.translate('capitulosAnotados')),
          ],
        ),
        const SizedBox(height: 8),
        for (final item in resumo.recentes) _recente(context, item),
        const SizedBox(height: 4),
      ],
    );
  }

  /// Ícone e valor na mesma linha, rótulo abaixo (o mesmo formato do card do histórico de leitura).
  Widget _indicador(BuildContext context, IconData icone, int valor, String rotulo) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icone, color: scheme.primary, size: 18),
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

  /// Uma anotação recente: livro, capítulo e versão, a data e o começo do texto; tocar abre a leitura.
  Widget _recente(BuildContext context, AnotacaoItem item) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final versao = item.versao.isEmpty ? '' : ' · ${item.versao}';
    final data = MaterialLocalizations.of(context).formatShortDate(item.anotacao.atualizadaEm.toLocal());
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _abrirLeitura(context, item),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.livro} ${item.capitulo.capiNumero}$versao',
                    style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                Text(data, style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
              ],
            ),
            Text(item.anotacao.texto, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
