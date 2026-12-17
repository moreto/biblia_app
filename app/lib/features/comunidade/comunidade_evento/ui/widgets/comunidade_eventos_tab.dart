import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comunidade/ui/comunidade_view.dart';
import '../../../comunidade/ui/comunidade_viewmodel.dart';
import '../comunidade_evento_aba_viewmodel.dart';
import '../comunidade_evento_view.dart';

/// Aba "Eventos" da tela de comunidades: a comunidade (as de "Minhas comunidades", com a seleção das outras abas)
/// e a agenda dela ([ComunidadeEventoPainel]). "Novo evento" fica na pílula inferior da tela.
class ComunidadeEventosTab extends StatelessWidget {
  const ComunidadeEventosTab({super.key, required this.viewModel, required this.comunidades});

  final ComunidadeEventoAbaViewmodel viewModel;

  /// Fonte das comunidades selecionáveis (a lista de "Minhas comunidades").
  final ComunidadeViewmodel comunidades;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([comunidades, viewModel]),
      builder: (context, _) {
        final lista = comunidades.minhas;
        if (lista == null) return const Loading();
        if (lista.isEmpty) return Center(child: Text(strings.translate('nenhumaComunidadeCadastrada')));

        final agenda = viewModel.agenda;
        if (agenda == null) {
          // As comunidades carregaram com a aba já aberta: escolhe depois deste quadro.
          WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.abrir(lista));
          return const Loading();
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: CampoLista<int?>(
                key: const Key('eventosComunidadeSelecao'),
                rotulo: strings.translate('comunidade'),
                valor: agenda.comuId,
                decoration: InputDecoration(
                  prefixIcon: ComunidadeView.icone(ComunidadeView.iconeComunidade, Icons.groups_outlined),
                ),
                opcoes: [
                  for (final resumo in lista)
                    if (resumo.comunidade.comuId != null)
                      OpcaoLista(resumo.comunidade.comuId, resumo.comunidade.comuNome),
                ],
                onChanged: (comuId) {
                  if (comuId == null) return;
                  final nome = lista.firstWhere((r) => r.comunidade.comuId == comuId).comunidade.comuNome;
                  viewModel.selecionar(comuId, nome);
                },
              ),
            ),
            Expanded(
              child: ComunidadeEventoPainel(
                key: ValueKey(agenda.comuId),
                viewModel: agenda,
                abrirLink: viewModel.abrirLink,
              ),
            ),
          ],
        );
      },
    );
  }
}
