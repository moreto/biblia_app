import 'package:app/config/campo_lista.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_solicitacao_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../comunidade/ui/comunidade_view.dart';
import 'comunidade_usuario_viewmodel.dart';
import 'widgets/comunidade_usuario_adicionar_dialog.dart';

/// Ações do menu de cada usuário.
enum _Acao { ativar, remover }

/// Aba "Participantes" da tela de comunidades: usuários vinculados à comunidade selecionada
/// (`/v1/comunidade-usuario/:comuId`). "Participantes" no menu de uma comunidade abre a aba com ela selecionada.
///
/// - Topo: seleção da comunidade (as do usuário, na ordem de "Minhas comunidades").
/// - Cada usuário mostra as iniciais, o nome, o `@usuario` e, se inativo, a marca "Inativo" (ativos primeiro). O
///   menu tem ativar/desativar e remover ([onRemover], que confirma). A inclusão é pelo botão "Adicionar usuário"
///   da parte inferior da tela ([ComunidadeUsuarioAdicionarDialog]).
/// - Primeiro carregamento: progresso; se falhar, mensagem com "Tentar novamente". Depois disso a lista é mantida e
///   a atualização, a troca de comunidade e as gravações mostram uma barra de progresso.
/// - Pedidos para entrar (`viewModel.pendentes`) ficam no topo da lista, em "Pedidos para entrar (n)": nome,
///   `@usuario`, a mensagem do pedido e os botões "Recusar" e "Aprovar" (`responderCommand`); depois vem "Membros".
/// - Sem usuários: `nenhumUsuarioNaComunidade`; sem comunidades: `nenhumaComunidadeCadastrada`.
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeUsuarios], [iconeAtivar], [iconeDesativar] e [iconeRemover], além de
/// `ComunidadeView.iconeComunidade`, `ComunidadeView.iconeAtualizar`, `ComunidadeView.iconeAcoes` e os de
/// [ComunidadeUsuarioAdicionarDialog].
class ComunidadeUsuarioView extends StatelessWidget {
  const ComunidadeUsuarioView({super.key, required this.viewModel, required this.onRemover});

  final ComunidadeUsuarioViewmodel viewModel;
  final ValueChanged<ComunidadeUsuarioModel> onRemover;

  /// Ícone da aba e da lista vazia.
  static const iconeUsuarios = 'account-multiple-outline';
  static const iconeAtivar = 'account-check-outline';
  static const iconeDesativar = 'account-cancel-outline';
  static const iconeRemover = 'account-remove-outline';
  static const iconePedidos = 'account-clock-outline';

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

    final usuarios = viewModel.usuarios;
    final pendentes = viewModel.pendentes;
    // Com pedidos, a lista começa por eles e separa os membros com um título.
    final itens = <Widget Function(BuildContext)>[
      if (pendentes.isNotEmpty) ...[
        (context) => _titulo(context, '${strings.translate('pedidosParaEntrar')} (${pendentes.length})', iconePedidos),
        for (final pedido in pendentes) (context) => _pedido(context, strings, pedido),
        (context) => _titulo(context, strings.translate('membros'), iconeUsuarios),
        if (usuarios.isEmpty) (context) => _vazio(context, strings),
      ],
      for (final membro in usuarios) (context) => _usuario(context, strings, membro),
    ];
    return Column(
      children: [
        if (viewModel.ocupado) const LinearProgressIndicator(),
        _selecao(context, strings),
        Expanded(
          child: RefreshIndicator(
            onRefresh: command.execute,
            child: itens.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SizedBox(height: constraints.maxHeight, child: _vazio(context, strings)),
                    ),
                  )
                : ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(top: 8, bottom: ViewBottomActions.margemInferior(context, 8)),
                    itemCount: itens.length,
                    itemBuilder: (context, index) => itens[index](context),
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

  /// Título de uma parte da lista ("Pedidos para entrar", "Membros").
  Widget _titulo(BuildContext context, String texto, String chaveIcone) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
      child: Row(
        children: [
          icone(chaveIcone, Icons.people_outline, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: scheme.primary),
            ),
          ),
        ],
      ),
    );
  }

  /// Pedido para entrar: quem pediu, a mensagem e os botões "Recusar" e "Aprovar".
  Widget _pedido(BuildContext context, AppLocalizations strings, ComunidadeSolicitacaoModel pedido) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final habilitado = !viewModel.ocupado;
    final nome = viewModel.nomeExibicao(udetNome: pedido.udetNome, udetUsuario: pedido.udetUsuario);
    final usuario = pedido.udetUsuario?.trim();
    final mensagem = pedido.csolMensagem?.trim();

    return Card(
      key: ValueKey('pedido${pedido.csolId}'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.onSurface,
                  child: Text(viewModel.iniciais(udetNome: pedido.udetNome, udetUsuario: pedido.udetUsuario)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nome ?? '#${pedido.usuaId}', style: textTheme.titleMedium, overflow: TextOverflow.ellipsis),
                      if (usuario != null && usuario.isNotEmpty && usuario != nome)
                        Text('@$usuario', style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
              ],
            ),
            if (mensagem != null && mensagem.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text('"$mensagem"', style: textTheme.bodyMedium?.copyWith(fontStyle: FontStyle.italic)),
              ),
            const SizedBox(height: 8),
            // Expanded: o tema dá largura infinita aos botões (minimumSize: Size.fromHeight), o que quebra numa Row.
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    key: ValueKey('recusarPedido${pedido.csolId}'),
                    onPressed: habilitado ? () => viewModel.responderCommand.execute((pedido, false)) : null,
                    style: TextButton.styleFrom(foregroundColor: scheme.error),
                    child: Text(strings.translate('recusar')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    key: ValueKey('aprovarPedido${pedido.csolId}'),
                    onPressed: habilitado ? () => viewModel.responderCommand.execute((pedido, true)) : null,
                    child: Text(strings.translate('aprovar')),
                  ),
                ),
              ],
            ),
          ],
        ),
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
            icone(iconeUsuarios, Icons.people_outline, size: 48, color: scheme.outline),
            const SizedBox(height: 12),
            Text(strings.translate('nenhumUsuarioNaComunidade'), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _usuario(BuildContext context, AppLocalizations strings, ComunidadeUsuarioModel membro) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final habilitado = !viewModel.ocupado;
    final nome = viewModel.nomeExibicao(udetNome: membro.udetNome, udetUsuario: membro.udetUsuario);
    final usuario = membro.udetUsuario?.trim();
    final ativo = membro.cusuAtivo;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: ativo ? scheme.primaryContainer : scheme.surfaceContainerHighest,
              foregroundColor: ativo ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
              child: Text(viewModel.iniciais(udetNome: membro.udetNome, udetUsuario: membro.udetUsuario)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nome ?? '#${membro.usuaId}',
                    style: textTheme.titleMedium?.copyWith(color: ativo ? null : scheme.onSurfaceVariant),
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (usuario != null && usuario.isNotEmpty && usuario != nome)
                    Text('@$usuario', style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (!ativo)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Chip(
                  label: Text(strings.translate('inativo')),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ),
            PopupMenuButton<_Acao>(
              tooltip: strings.translate('acoes'),
              enabled: habilitado,
              icon: icone(ComunidadeView.iconeAcoes, Icons.more_vert),
              onSelected: (acao) => switch (acao) {
                _Acao.ativar => viewModel.ativarCommand.execute(membro),
                _Acao.remover => onRemover(membro),
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _Acao.ativar,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: ativo
                        ? icone(iconeDesativar, Icons.person_off_outlined)
                        : icone(iconeAtivar, Icons.how_to_reg_outlined),
                    title: Text(strings.translate(ativo ? 'desativar' : 'ativar')),
                  ),
                ),
                PopupMenuItem(
                  value: _Acao.remover,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: icone(iconeRemover, Icons.person_remove_outlined, color: scheme.error),
                    title: Text(strings.translate('remover')),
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
