import 'package:app/config/campo_lista.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../comunidade/ui/comunidade_view.dart';
import '../../comunidade_lista/ui/widgets/lideranca_card.dart';
import '../../comunidade_lista/use_case/comunidade_lista_usecase.dart';
import 'comunidade_humanograma_viewmodel.dart';

/// Ações do menu de cada pessoa.
enum _Acao { editar, excluir }

/// Aba "Liderança" da tela de comunidades: humanograma da comunidade selecionada
/// (`/v1/comunidade-humanograma-dto/:comuId`), as pessoas com o cargo.
///
/// - Topo: seleção da comunidade (as do usuário, na ordem de "Minhas comunidades").
/// - Cada pessoa é um card com o nome e, abaixo, o cargo (`semCargo` se não tiver) e o `@usuario`, na estrutura
///   hierárquica (`ComunidadeListaUseCase.hierarquia`), no mesmo visual da tela de menus ([LiderancaCard], também
///   usado no detalhe da comunidade da busca). No mesmo nível, por cargo (sequência e nome) e nome da pessoa. Quem tem subordinados tem o botão de recolher/expandir, com a quantidade de subordinados diretos.
///   Tocar no card edita ([onEditar]) e o menu tem editar e excluir ([onExcluir]). A inclusão é pelo botão
///   "Adicionar à liderança" da parte inferior da tela.
/// - Primeiro carregamento: progresso; se falhar, mensagem com "Tentar novamente". Depois disso a lista é mantida e
///   a atualização, a troca de comunidade, a gravação e a exclusão mostram uma barra de progresso.
/// - Sem liderança: `nenhumaLiderancaCadastrada`; sem comunidades: `nenhumaComunidadeCadastrada`.
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeLideranca] e [iconePessoa], além de `ComunidadeView.iconeComunidade`,
/// `ComunidadeView.iconeAcoes`, `ComunidadeView.iconeEditar` e `ComunidadeView.iconeExcluir`.
class ComunidadeHumanogramaView extends StatelessWidget {
  const ComunidadeHumanogramaView({
    super.key,
    required this.viewModel,
    required this.onEditar,
    required this.onExcluir,
  });

  final ComunidadeHumanogramaViewmodel viewModel;
  final ValueChanged<ComunidadeHumanogramaModel> onEditar;
  final ValueChanged<ComunidadeHumanogramaModel> onExcluir;

  /// Ícone da aba e da lista vazia (o mesmo da seção "Liderança" do detalhe da comunidade).
  static const iconeLideranca = 'sitemap-outline';

  /// Ícone de cada pessoa.
  static const iconePessoa = LiderancaCard.iconePessoa;

  /// Ícone de [IconsMap.mdiIcons] pela chave; usa [fallback] se a chave não estiver mapeada.
  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      ComunidadeView.icone(chave, fallback, color: color, size: size);

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: viewModel, builder: (context, _) => _conteudo(context));
  }

  Widget _conteudo(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final command = viewModel.carregarCommand;
    final comunidades = viewModel.comunidades;

    if (comunidades == null && !command.error) return const Loading();
    if (comunidades == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.translate(ComunidadeView.mensagemErro(command.result)), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: command.running ? null : command.execute,
                icon: icone(ComunidadeView.iconeAtualizar, Icons.refresh),
                label: Text(strings.translate('tentarNovamente')),
              ),
            ],
          ),
        ),
      );
    }
    if (comunidades.isEmpty) {
      return Center(child: Text(strings.translate('nenhumaComunidadeCadastrada')));
    }

    final lideranca = viewModel.estruturaVisivel;
    final subordinados = viewModel.subordinados;
    return Column(
      children: [
        if (viewModel.ocupado) const LinearProgressIndicator(),
        _selecao(context, strings),
        Expanded(
          child: RefreshIndicator(
            onRefresh: command.execute,
            child: lideranca.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(height: constraints.maxHeight, child: _vazio(context, strings)),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: 8, bottom: ViewBottomActions.margemInferior(context, 8)),
                    itemCount: lideranca.length,
                    itemBuilder: (context, index) =>
                        _pessoa(context, strings, lideranca[index], subordinados[lideranca[index].pessoa.chumId] ?? 0),
                  ),
          ),
        ),
      ],
    );
  }

  /// Seleção da comunidade, no topo (mesmo estilo das abas "Endereços" e "Contatos").
  Widget _selecao(BuildContext context, AppLocalizations strings) {
    final selecionada = viewModel.selecionada?.comunidade.comuId;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: CampoLista<int?>(
        rotulo: strings.translate('comunidade'),
        valor: selecionada,
        decoration: InputDecoration(prefixIcon: icone(ComunidadeView.iconeComunidade, Icons.groups_outlined)),
        opcoes: [
          for (final resumo in viewModel.comunidades ?? const [])
            OpcaoLista<int?>(resumo.comunidade.comuId, resumo.comunidade.comuNome),
        ],
        onChanged: viewModel.ocupado ? null : (comuId) => comuId == null ? null : viewModel.selecionar(comuId),
      ),
    );
  }

  Widget _vazio(BuildContext context, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            icone(iconeLideranca, Icons.account_tree_outlined, size: 48, color: scheme.outline),
            const SizedBox(height: 12),
            Text(strings.translate('nenhumaLiderancaCadastrada'), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  /// Card da pessoa ([LiderancaCard]) com o menu de editar e excluir.
  Widget _pessoa(BuildContext context, AppLocalizations strings, LiderancaNo no, int qtdSubordinados) {
    final pessoa = no.pessoa;
    final scheme = Theme.of(context).colorScheme;
    final habilitado = !viewModel.ocupado;
    final cargo = pessoa.chcaCargo?.trim();
    final usuario = pessoa.udetUsuario != null && pessoa.udetNome?.trim().isNotEmpty == true
        ? '@${pessoa.udetUsuario}'
        : null;

    return LiderancaCard(
      no: no,
      subtitulo: [if (cargo == null || cargo.isEmpty) strings.translate('semCargo') else cargo, ?usuario],
      subordinados: qtdSubordinados,
      recolhido: viewModel.isRecolhido(pessoa),
      onAlternarRecolhido: () => viewModel.alternarRecolhido(pessoa),
      onTap: habilitado ? () => onEditar(pessoa) : null,
      acoes: [
        PopupMenuButton<_Acao>(
          tooltip: strings.translate('acoes'),
          enabled: habilitado,
          icon: icone(ComunidadeView.iconeAcoes, Icons.more_vert),
          onSelected: (acao) => switch (acao) {
            _Acao.editar => onEditar(pessoa),
            _Acao.excluir => onExcluir(pessoa),
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _Acao.editar,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: icone(ComunidadeView.iconeEditar, Icons.edit_outlined),
                title: Text(strings.translate('editar')),
              ),
            ),
            PopupMenuItem(
              value: _Acao.excluir,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: icone(ComunidadeView.iconeExcluir, Icons.delete_outline, color: scheme.error),
                title: Text(strings.translate('excluir')),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
