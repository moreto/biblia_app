import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comunidade/ui/comunidade_view.dart';
import '../../use_case/comunidade_lista_usecase.dart';
import 'ligacao_hierarquia.dart';

/// Pessoa da liderança de uma comunidade na estrutura organizacional (`ComunidadeListaUseCase.hierarquia`), no
/// mesmo visual da tela de menus (Admin › Menus). Usado na aba "Liderança" e no detalhe da comunidade da busca.
///
/// - Quem está no topo (nível 0): card elevado, ícone maior em destaque e nome em negrito.
/// - Subordinado: card contornado e compacto, com ícone menor.
/// - A linha de ligação ([LigacaoHierarquia]) sai de baixo do ícone do superior e chega ao card do subordinado:
///   cada nível é recuado [kRecuoNivel].
/// - Abaixo do nome, as partes de [subtitulo] separadas por " · " (cada uma num `Text`).
/// - Com [subordinados] (diretos) ou [recolhido], o botão de recolher/expandir ([onAlternarRecolhido]), com a
///   quantidade; depois dele, as [acoes].
///
/// Ícone da pessoa (em `IconsMap.mdiIcons`): [iconePessoa].
class LiderancaCard extends StatelessWidget {
  const LiderancaCard({
    super.key,
    required this.no,
    this.subtitulo = const [],
    this.subordinados = 0,
    this.recolhido = false,
    this.onAlternarRecolhido,
    this.onTap,
    this.acoes = const [],
    this.margem = kMargem,
  });

  final LiderancaNo no;
  final List<String> subtitulo;

  /// Quantidade de subordinados diretos (`ComunidadeListaUseCase.subordinadosDiretos`).
  final int subordinados;
  final bool recolhido;
  final VoidCallback? onAlternarRecolhido;
  final VoidCallback? onTap;
  final List<Widget> acoes;

  /// Margem lateral (esquerda e direita) dos cards.
  final double margem;

  /// Ícone de cada pessoa.
  static const iconePessoa = 'account-outline';

  /// Margem lateral padrão dos cards (a da aba "Liderança").
  static const kMargem = 16.0;

  /// Espaço acima e abaixo de cada card (a linha para os subordinados sai pelo de baixo).
  static const kEspaco = 3.0;

  /// Raio do ícone de quem está no topo e dos subordinados (como na tela de menus).
  static const kRaioTopo = 20.0;
  static const kRaioSubordinado = 16.0;

  /// Recuo do ícone dentro do card (padding do `ListTile`).
  static const kPaddingCard = 16.0;

  /// Traço da linha até o card do subordinado.
  static const kCotovelo = 14.0;

  /// Recuo por nível: a linha de cada nível passa no centro do ícone do card do nível acima.
  static const kRecuoNivel = kPaddingCard + kRaioSubordinado + kCotovelo;

  @override
  Widget build(BuildContext context) {
    final topo = no.nivel == 0;
    return LigacaoHierarquia(
      no: no,
      inicio: margem,
      // coluna do nível 1: no centro do ícone do card de quem está no topo
      primeiraColuna: margem + kPaddingCard + kRaioTopo,
      recuo: kRecuoNivel,
      cotovelo: kCotovelo,
      margemInferior: kEspaco,
      child: Padding(
        padding: EdgeInsets.only(top: topo ? kEspaco + 5 : kEspaco, bottom: kEspaco),
        child: _card(context, topo),
      ),
    );
  }

  Widget _icone(ColorScheme scheme, bool topo) {
    final cor = topo ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return CircleAvatar(
      radius: topo ? kRaioTopo : kRaioSubordinado,
      backgroundColor: topo ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      foregroundColor: cor,
      child: ComunidadeView.icone(iconePessoa, Icons.person_outline, size: topo ? 22 : 18, color: cor),
    );
  }

  Widget _card(BuildContext context, bool topo) {
    final pessoa = no.pessoa;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppLocalizations.of(context);
    final secundario = (topo ? textTheme.bodyMedium : textTheme.bodySmall)?.copyWith(color: scheme.onSurfaceVariant);

    return Card(
      key: ValueKey('lideranca${pessoa.chumId}'),
      margin: EdgeInsets.only(right: margem),
      elevation: topo ? 1 : 0,
      shape: topo
          ? null
          : RoundedRectangleBorder(
              side: BorderSide(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(12),
            ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        dense: !topo,
        contentPadding: const EdgeInsets.only(left: kPaddingCard, right: 4),
        leading: _icone(scheme, topo),
        title: Text(pessoa.nome, style: topo ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600) : null),
        subtitle: subtitulo.isEmpty
            ? null
            : Row(
                children: [
                  for (final (i, parte) in subtitulo.indexed) ...[
                    if (i > 0) Text(' · ', style: secundario),
                    Flexible(
                      child: Text(parte, maxLines: 1, overflow: TextOverflow.ellipsis, style: secundario),
                    ),
                  ],
                ],
              ),
        onTap: onTap,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (subordinados > 0 || recolhido)
              IconButton(
                key: ValueKey('recolherLideranca${pessoa.chumId}'),
                tooltip: strings.translate(recolhido ? 'expandir' : 'recolher'),
                icon: Badge.count(count: subordinados, child: Icon(recolhido ? Icons.expand_more : Icons.expand_less)),
                onPressed: onAlternarRecolhido,
              ),
            ...acoes,
          ],
        ),
      ),
    );
  }
}
