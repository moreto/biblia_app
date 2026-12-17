import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/plano/plano_model.dart';
import '../../../../l10n/app_localizations.dart';
import '../../use_case/plano_usecase.dart';

/// Troca `{0}`, `{1}`... do texto traduzido pelos [valores].
String preencherPlano(String texto, List<String> valores) {
  var resultado = texto;
  for (var i = 0; i < valores.length; i++) {
    resultado = resultado.replaceAll('{$i}', valores[i]);
  }
  return resultado;
}

/// Data curta (dd/mm/aaaa) no fuso do aparelho.
String dataPlano(DateTime data) {
  final local = data.toLocal();
  String dois(int n) => n.toString().padLeft(2, '0');
  return '${dois(local.day)}/${dois(local.month)}/${local.year}';
}

/// Chave do título do recurso (`planoRecurso<Recurso>`, ex.: `planoRecursoAnotacoes`).
String chaveRecursoPlano(String recurso) =>
    recurso.isEmpty ? 'planoRecurso' : 'planoRecurso${recurso[0].toUpperCase()}${recurso.substring(1)}';

/// O plano de agora: o nome, a comunidade (no plano dela), a situação (renova em, vale até, concedido, cobrança
/// pendente) e, na assinatura de uma loja, o botão de gerenciar nela.
class PlanoAtualCard extends StatelessWidget {
  const PlanoAtualCard({super.key, required this.vigente, this.onGerenciar});

  final PlanoVigenteModel vigente;
  final VoidCallback? onGerenciar;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final fim = vigente.fim == null ? null : dataPlano(vigente.fim!);

    final situacao = switch (vigente) {
      PlanoVigenteModel(concedido: true) when fim != null => preencherPlano(strings.translate('planoConcedidoAte'), [
        fim,
      ]),
      PlanoVigenteModel(concedido: true) => strings.translate('planoConcedido'),
      PlanoVigenteModel(emCarencia: true) => strings.translate('planoCarencia'),
      PlanoVigenteModel(assinaturaNaLoja: true, renovacao: true) when fim != null => preencherPlano(
        strings.translate('planoRenovaEm'),
        [fim],
      ),
      PlanoVigenteModel(assinaturaNaLoja: true) when fim != null => preencherPlano(strings.translate('planoValeAte'), [
        fim,
      ]),
      PlanoVigenteModel(daComunidade: true) => strings.translate('planoComunidadeGratisDescricao'),
      _ => strings.translate('planoGratisDescricao'),
    };

    return Card(
      color: vigente.gratis ? null : colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              vigente.comuNome ?? strings.translate('planoAtual'),
              style: theme.textTheme.labelMedium,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Icon(
                  vigente.gratis ? Icons.workspace_premium_outlined : Icons.workspace_premium_rounded,
                  color: vigente.gratis ? colors.onSurfaceVariant : colors.onPrimaryContainer,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(strings.translate(vigente.chaveNome), style: theme.textTheme.titleLarge)),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              situacao,
              style: theme.textTheme.bodyMedium?.copyWith(color: vigente.emCarencia ? colors.error : null),
            ),
            if (onGerenciar != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: onGerenciar,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(strings.translate('gerenciarAssinatura')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// O uso de um recurso no plano: "12 de 30" com a barra, "12 · sem limite" ou "Não incluído no plano".
class PlanoUsoLinha extends StatelessWidget {
  const PlanoUsoLinha({super.key, required this.limite});

  final PlanoLimiteModel limite;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final total = limite.limite;
    final texto = limite.ilimitado
        ? preencherPlano(strings.translate('planoUsoIlimitado'), ['${limite.uso}'])
        : limite.bloqueado
        ? strings.translate('planoNaoIncluido')
        : preencherPlano(strings.translate('planoUsoDe'), ['${limite.uso}', '$total']);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(strings.translate(chaveRecursoPlano(limite.recurso)))),
              Text(
                texto,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: limite.esgotado ? colors.error : colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (total != null && total > 0) ...[
            const SizedBox(height: AppSpacing.xs),
            LinearProgressIndicator(
              value: (limite.uso / total).clamp(0, 1).toDouble(),
              color: limite.esgotado ? colors.error : null,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ],
        ],
      ),
    );
  }
}

/// Um plano à venda: a descrição, o que ele libera (os limites de cada recurso) e um botão por período com o preço
/// da loja. Sem [opcoes] (já assinante, concedido, loja indisponível, sem permissão), sem botões; no plano de agora,
/// o selo "Seu plano".
class PlanoOfertaCard extends StatelessWidget {
  const PlanoOfertaCard({super.key, required this.plano, required this.opcoes, this.atual = false, this.onComprar});

  final PlanoModel plano;
  final List<OpcaoAssinatura> opcoes;
  final bool atual;
  final ValueChanged<OpcaoAssinatura>? onComprar;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (atual)
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  avatar: const Icon(Icons.check_circle_rounded, size: 18),
                  label: Text(strings.translate('planoSeu')),
                ),
              ),
            Text(strings.translate('${plano.chaveNome}Descricao'), style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.sm),
            for (final limite in plano.limites)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(Icons.check_rounded, size: 18, color: theme.colorScheme.primary),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        '${strings.translate(chaveRecursoPlano(limite.recurso))}: '
                        '${limite.ilimitado ? strings.translate('planoSemLimite') : '${limite.limite}'}',
                      ),
                    ),
                  ],
                ),
              ),
            for (final opcao in opcoes) ...[
              const SizedBox(height: AppSpacing.sm),
              FilledButton(
                onPressed: onComprar == null ? null : () => onComprar!(opcao),
                child: Text(
                  preencherPlano(
                    strings.translate(opcao.periodo == kPlanoPeriodoAnual ? 'planoPrecoAno' : 'planoPrecoMes'),
                    [opcao.preco],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Sem conseguir carregar o plano: a mensagem e "Tentar novamente".
class PlanoErro extends StatelessWidget {
  const PlanoErro({super.key, required this.onTentar});

  final VoidCallback onTentar;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.translate('planoNaoCarregado'), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(onPressed: onTentar, child: Text(strings.translate('tentarNovamente'))),
          ],
        ),
      ),
    );
  }
}
