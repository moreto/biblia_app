import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../comunidade/ui/comunidade_view.dart';
import '../../../comunidade_evento/ui/widgets/evento_card.dart';
import '../../use_case/comunidade_lista_usecase.dart';

/// Card de uma comunidade nas telas "Encontrar comunidades" e "Comunidades que participo": ícone do tipo
/// (`ctip_icone`; sem ele, o padrão), nome, tipo · denominação, endereço e bairro · cidade - UF (só o que houver). A
/// imagem de capa ([ComunidadeLocalModel.capaUrl]), se houver, aparece no topo.
/// Tocar chama [onTap] (as telas abrem o detalhe).
class ComunidadeCard extends StatelessWidget {
  const ComunidadeCard({super.key, required this.comunidade, required this.onTap});

  final ComunidadeLocalModel comunidade;
  final VoidCallback onTap;

  /// Ícone das linhas de endereço (em `IconsMap.mdiIcons`).
  static const iconeEndereco = 'map-marker-outline';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final secundario = textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final descricao = ComunidadeListaUseCase.descricao(comunidade);
    final endereco = ComunidadeListaUseCase.linhaEndereco(comunidade);
    final local = ComunidadeListaUseCase.linhaLocal(comunidade);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: _comCapa(
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  child: ComunidadeView.iconeDaComunidade(comunidade.ctipIcone, color: scheme.onPrimaryContainer),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(comunidade.comuNome, style: textTheme.titleMedium),
                      if (descricao != null) ...[const SizedBox(height: 2), Text(descricao, style: secundario)],
                      if (endereco != null || local != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ComunidadeView.icone(iconeEndereco, Icons.place_outlined, size: 18, color: scheme.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (endereco != null) Text(endereco, style: textTheme.bodyMedium),
                                  if (local != null) Text(local, style: secundario),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _comCapa(Widget conteudo) => switch (comunidade.capaUrl) {
    null => conteudo,
    final url => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [EventoCard.capaImagem(url, altura: 140), conteudo],
    ),
  };
}
