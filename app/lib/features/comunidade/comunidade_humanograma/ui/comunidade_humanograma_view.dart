import 'package:app/config/campo_lista.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../comunidade/ui/comunidade_view.dart';
import '../../comunidade_lista/ui/widgets/ligacao_hierarquia.dart';
import '../../comunidade_lista/use_case/comunidade_lista_usecase.dart';
import 'comunidade_humanograma_viewmodel.dart';

/// Ações do menu de cada pessoa.
enum _Acao { editar, excluir }

/// Aba "Liderança" da tela de comunidades: humanograma da comunidade selecionada
/// (`/v1/comunidade-humanograma-dto/:comuId`), as pessoas com o cargo.
///
/// - Topo: seleção da comunidade (as do usuário, na ordem de "Minhas comunidades").
/// - Cada pessoa é um card com o nome e, abaixo, o cargo (`semCargo` se não tiver) e o `@usuario`, na estrutura
///   hierárquica (`ComunidadeListaUseCase.hierarquia`), no mesmo visual da tela de menus (Admin › Menus): quem está
///   no topo é um card elevado com o ícone maior em destaque e o nome em negrito; os subordinados são cards
///   contornados e compactos, abaixo do superior, ligados a ele por linhas que saem de baixo do ícone dele
///   ([LigacaoHierarquia]; recuo de [kRecuoNivel] por nível). No mesmo nível, por cargo (sequência e nome) e nome da
///   pessoa. Quem tem subordinados tem o botão de recolher/expandir, com a quantidade de subordinados diretos.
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
  static const iconePessoa = 'account-outline';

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
                    itemBuilder: (context, index) {
                      final no = lideranca[index];
                      return LigacaoHierarquia(
                        no: no,
                        inicio: kMargem,
                        primeiraColuna: kColunaTopo,
                        recuo: kRecuoNivel,
                        cotovelo: kCotovelo,
                        margemInferior: kEspaco,
                        child: Padding(
                          padding: EdgeInsets.only(top: no.nivel == 0 ? kEspaco + 5 : kEspaco, bottom: kEspaco),
                          child: _pessoa(context, strings, no, subordinados[no.pessoa.chumId] ?? 0),
                        ),
                      );
                    },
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

  /// Margem lateral dos cards.
  static const kMargem = 16.0;

  /// Espaço acima e abaixo de cada card (a linha para os subordinados sai pelo de baixo).
  static const kEspaco = 3.0;

  /// Raio do ícone de quem está no topo e dos subordinados (como na tela de menus).
  static const kRaioTopo = 20.0;
  static const kRaioSubordinado = 16.0;

  /// Recuo do ícone dentro do card (padding do `ListTile`).
  static const _paddingCard = 16.0;

  /// Coluna da linha do nível 1: no centro do ícone do card de quem está no topo.
  static const kColunaTopo = kMargem + _paddingCard + kRaioTopo;

  /// Traço da linha até o card do subordinado.
  static const kCotovelo = 14.0;

  /// Recuo por nível: a linha de cada nível passa no centro do ícone do card do nível acima.
  static const kRecuoNivel = _paddingCard + kRaioSubordinado + kCotovelo;

  Widget _icone(BuildContext context, {required bool topo}) {
    final scheme = Theme.of(context).colorScheme;
    return CircleAvatar(
      radius: topo ? kRaioTopo : kRaioSubordinado,
      backgroundColor: topo ? scheme.primaryContainer : scheme.surfaceContainerHighest,
      foregroundColor: topo ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      child: icone(
        iconePessoa,
        Icons.person_outline,
        size: topo ? 22 : 18,
        color: topo ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
      ),
    );
  }

  /// Card da pessoa, no visual da tela de menus: no topo elevado e destacado; subordinado contornado e compacto.
  Widget _pessoa(BuildContext context, AppLocalizations strings, LiderancaNo no, int qtdSubordinados) {
    final pessoa = no.pessoa;
    final topo = no.nivel == 0;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final habilitado = !viewModel.ocupado;
    final cargo = pessoa.chcaCargo?.trim();
    final usuario = pessoa.udetUsuario != null && pessoa.udetNome?.trim().isNotEmpty == true
        ? '@${pessoa.udetUsuario}'
        : null;
    final recolhido = viewModel.isRecolhido(pessoa);
    final secundario = (topo ? textTheme.bodyMedium : textTheme.bodySmall)?.copyWith(color: scheme.onSurfaceVariant);

    return Card(
      key: ValueKey('lideranca${pessoa.chumId}'),
      margin: const EdgeInsets.only(right: kMargem),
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
        contentPadding: const EdgeInsets.only(left: _paddingCard, right: 4),
        leading: _icone(context, topo: topo),
        title: Text(pessoa.nome, style: topo ? textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600) : null),
        subtitle: Row(
          children: [
            Flexible(
              child: Text(
                cargo == null || cargo.isEmpty ? strings.translate('semCargo') : cargo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: secundario,
              ),
            ),
            if (usuario != null) ...[
              Text(' · ', style: secundario),
              Flexible(
                child: Text(usuario, maxLines: 1, overflow: TextOverflow.ellipsis, style: secundario),
              ),
            ],
          ],
        ),
        onTap: habilitado ? () => onEditar(pessoa) : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (qtdSubordinados > 0 || recolhido)
              IconButton(
                key: ValueKey('recolherLideranca${pessoa.chumId}'),
                tooltip: strings.translate(recolhido ? 'expandir' : 'recolher'),
                icon: Badge.count(
                  count: qtdSubordinados,
                  child: Icon(recolhido ? Icons.expand_more : Icons.expand_less),
                ),
                onPressed: () => viewModel.alternarRecolhido(pessoa),
              ),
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
        ),
      ),
    );
  }
}
