import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show HighlightColor, ReadingColors;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:service/service.dart';

import '../../../../../routing/routes.dart';
import '../use_case/marcacoes_resumo_usecase.dart';
import 'marcacoes_resumo_viewmodel.dart';

/// Widget da dashboard: card com o resumo do marca-texto da leitura (o do aparelho, sincronizado com a conta).
///
/// - Cabeçalho: ícone ([iconeCard]) e título "Marcações do texto".
/// - Com marcações: total de marcações, de versículos e de capítulos marcados, quantas de cada cor e os
///   [MarcacoesResumoUseCase.kRecentes] capítulos marcados por último (livro, capítulo, versão e as cores); tocar num
///   deles abre a leitura no capítulo, na versão das marcações. Ao voltar, o resumo é recarregado.
/// - Sem marcações: mensagem de lista vazia.
/// - Carregando sem resumo: indicador de progresso. Erro sem resumo: mensagem traduzida e "Tentar novamente".
class MarcacoesResumoView extends StatelessWidget {
  const MarcacoesResumoView({super.key, required this.viewModel});

  final MarcacoesResumoViewmodel viewModel;

  /// Ícone do card (em [IconsMap.mdiIcons]).
  static const iconeCard = 'marker';

  /// Mensagem (chave de tradução) do erro do comando.
  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: viewModel, builder: (context, child) => _card(context));
  }

  Future<void> _abrirLeitura(BuildContext context, CapituloMarcado capitulo) async {
    final destino = viewModel.destino(capitulo);
    await context.push(Uri(path: Routes.bibliaLeitura, queryParameters: destino.toQuery()).toString());
    viewModel.atualizar();
  }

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
    } else if (resumo.marcacoes == 0) {
      corpo = Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          strings.translate('nenhumaMarcacao'),
          style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      );
    } else {
      corpo = _conteudo(context, strings, resumo);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(IconsMap.mdiIcons[iconeCard] ?? Icons.border_color_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(strings.translate('marcacoesTexto'), style: theme.textTheme.labelLarge)),
              ],
            ),
            const SizedBox(height: 12),
            corpo,
          ],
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
            Text(strings.translate(mensagemErro(command.result)), textAlign: TextAlign.center),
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

  Widget _conteudo(BuildContext context, AppLocalizations strings, ResumoMarcacoes resumo) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _indicador(context, Icons.border_color_outlined, resumo.marcacoes, strings.translate('marcacoes')),
            _indicador(
              context,
              Icons.format_quote_outlined,
              resumo.versiculos,
              strings.translate('versiculosMarcados'),
            ),
            _indicador(context, Icons.menu_book_outlined, resumo.capitulos, strings.translate('capitulosMarcados')),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final cor in HighlightColor.values)
              if ((resumo.porCor[cor] ?? 0) > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _bolinha(context, cor, 12),
                    const SizedBox(width: 4),
                    Text('${resumo.porCor[cor]}', style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
          ],
        ),
        const SizedBox(height: 8),
        for (final capitulo in resumo.recentes) _capitulo(context, capitulo),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _bolinha(BuildContext context, HighlightColor cor, double tamanho) {
    final cores = Theme.of(context).extension<ReadingColors>();
    return Container(
      width: tamanho,
      height: tamanho,
      decoration: BoxDecoration(
        color: cores?.highlight(cor) ?? Theme.of(context).colorScheme.secondaryContainer,
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    );
  }

  /// Ícone e valor na mesma linha, rótulo abaixo (o mesmo formato dos outros cards de resumo).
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

  /// Um capítulo marcado: livro, capítulo e versão, as cores usadas nele e a seta; tocar abre a leitura.
  Widget _capitulo(BuildContext context, CapituloMarcado capitulo) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final versao = capitulo.versao.isEmpty ? '' : ' · ${capitulo.versao}';
    final cores = [
      for (final cor in HighlightColor.values)
        if (capitulo.marcas.any((m) => m.cor == cor)) cor,
    ];
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _abrirLeitura(context, capitulo),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${capitulo.livro} ${capitulo.capitulo.capiNumero}$versao',
                style: textTheme.labelLarge?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
              ),
            ),
            for (final cor in cores)
              Padding(padding: const EdgeInsets.only(left: 4), child: _bolinha(context, cor, 10)),
            const SizedBox(width: 8),
            Text('${capitulo.marcas.length}', style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant)),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
