import 'package:app/config/command.dart';
import 'package:app/config/dialog_sheet.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../../../../data/model/comunidade/comunidade_local_model.dart';
import '../../../../../data/model/moderacao/moderacao_model.dart';
import '../../../../moderacao/denuncia/ui/denuncia_sheet.dart';
import '../../../../moderacao/denuncia/ui/denuncia_viewmodel.dart';
import '../../../comunidade/ui/comunidade_view.dart';
import '../../../comunidade_evento/ui/comunidade_evento_view.dart';
import '../../../comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import '../../../comunidade_imagem/ui/widgets/comunidade_imagens_secao.dart';
import '../../../comunidade_contato/use_case/comunidade_contato_usecase.dart';
import '../../use_case/comunidade_lista_usecase.dart';
import '../comunidade_lista_viewmodel.dart';
import 'lideranca_card.dart';
import 'mensagem_lideranca_sheet.dart';
import 'solicitar_entrada_sheet.dart';

/// Detalhe de uma comunidade da tela "Encontrar comunidades", aberto ao tocar no card (no `DialogBottomSheet`, [show]).
///
/// - Topo (já conhecido pela lista): ícone do tipo, nome, tipo e denominação.
/// - Seções carregadas ao abrir (`detalheCommand`, em paralelo): membros ativos (só a quantidade), endereços (todos,
///   com CEP), contatos (cada campo preenchido) e liderança (humanograma: nome e cargo, na estrutura organizacional,
///   no mesmo visual da aba "Liderança" e da tela de menus ([LiderancaCard]): cada pessoa abaixo do superior, ligada a
///   ele; quem tem subordinados pode recolhê-los e expandi-los, com a quantidade).
/// - Tudo que tem ação fica clicável e mostra o botão dela:
///   - endereço: tocar ou o botão de mapa abre o mapa (`mapaCommand`);
///   - contato: o valor aparece como link; tocar ou o botão da ação ([ContatoAcao]: ligar, WhatsApp, enviar e-mail ou
///     abrir link) abre fora do app (`acessarCommand`); erro em SnackBar;
///   - endereço e contato têm o botão "copiar" ([iconeCopiar]); o toque longo também copia. A cópia confirma em
///     SnackBar (`copiadoAreaTransferencia`).
/// - Seção que falhou mostra `naoFoiPossivelCarregar`; vazia, a mensagem própria (`nenhumEnderecoCadastrado`,
///   `nenhumContatoCadastrado`, `nenhumaLiderancaCadastrada`).
/// - Liderança: cada pessoa (menos o próprio usuário) tem o botão "Enviar mensagem" ([MensagemLiderancaSheet]); a
///   API grava a mensagem e avisa por e-mail (`mensagemLiderancaCommand`). O erro (inclusive da moderação) aparece no
///   próprio sheet, que continua aberto para corrigir; enviada, a confirmação também aparece no sheet.
///
/// - Participação (logo abaixo dos membros, `participacaoCommand`): quem criou ou participa vê a situação; com pedido
///   pendente, "Desistir do pedido"; senão "Pedir para entrar" ([SolicitarEntradaSheet], mensagem opcional; o criador
///   aprova). O erro do pedido (inclusive da moderação) aparece no próprio sheet, que continua aberto; pedido enviado
///   e desistência mostram SnackBar.
/// - "Eventos" (abaixo da participação) fecha o detalhe e abre a agenda da comunidade ([ComunidadeEventoView]).
/// - Imagens ([ComunidadeImagensSecao], com [criarImagens]): a galeria; o criador e a liderança adicionam e alteram,
///   e [onImagensAlteradas] avisa a lista (a capa do card pode ter mudado).
/// - Com [denunciaViewModel], a ação "Denunciar" ([DenunciaSheet]) ao lado de "Fechar" denuncia o nome da comunidade.
///
/// Ícones (em `IconsMap.mdiIcons`): [iconeMembros], [iconeEndereco], [iconeContato], [iconeLideranca], o
/// `ContatoCampo.icone` de cada contato, [MensagemLiderancaSheet.icone] e [DenunciaSheet.icone].
class ComunidadeDetalheDialog extends StatefulWidget {
  const ComunidadeDetalheDialog({
    super.key,
    required this.viewModel,
    required this.comunidade,
    this.denunciaViewModel,
    this.criarImagens,
    this.onImagensAlteradas,
  });

  final ComunidadeListaViewmodel viewModel;
  final ComunidadeLocalModel comunidade;
  final DenunciaViewmodel? denunciaViewModel;

  /// Imagens da comunidade; nulo esconde a seção.
  final CriarComunidadeImagens? criarImagens;
  final VoidCallback? onImagensAlteradas;

  static const iconeMembros = 'account-multiple-outline';
  static const iconeEndereco = 'map-marker-outline';
  static const iconeContato = 'card-account-phone-outline';
  static const iconeLideranca = 'sitemap-outline';
  static const iconeMapa = 'map-search-outline';
  static const iconePedir = 'account-plus-outline';
  static const iconePendente = 'account-clock-outline';
  static const iconeParticipa = 'account-check-outline';
  static const iconeCopiar = 'content-copy';

  static Future<void> show(
    BuildContext context, {
    required ComunidadeListaViewmodel viewModel,
    required ComunidadeLocalModel comunidade,
    DenunciaViewmodel? denunciaViewModel,
    CriarComunidadeImagens? criarImagens,
    VoidCallback? onImagensAlteradas,
  }) => DialogSheet.show<void>(
    context,
    cabecalho: _Cabecalho(viewModel: viewModel, comunidade: comunidade),
    conteudo: ComunidadeDetalheDialog(
      viewModel: viewModel,
      comunidade: comunidade,
      denunciaViewModel: denunciaViewModel,
      criarImagens: criarImagens,
      onImagensAlteradas: onImagensAlteradas,
    ),
  );

  @override
  State<ComunidadeDetalheDialog> createState() => _ComunidadeDetalheDialogState();
}

class _ComunidadeDetalheDialogState extends State<ComunidadeDetalheDialog> {
  ComunidadeListaViewmodel get _vm => widget.viewModel;

  /// Pessoas da liderança com os subordinados recolhidos (só neste detalhe).
  final _recolhidos = <int>{};

  @override
  void initState() {
    super.initState();
    _vm.acessarCommand.addListener(_onAcessar);
    _vm.mapaCommand.addListener(_onAcessar);
    _vm.cancelarCommand.addListener(_onPedido);
    // Depois do primeiro frame: o comando notifica a tela da lista, que está em build quando o dialog abre.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _vm.detalheCommand.execute(widget.comunidade.comuId);
      _vm.participacaoCommand.execute(widget.comunidade);
    });
  }

  @override
  void dispose() {
    _vm.acessarCommand.removeListener(_onAcessar);
    _vm.mapaCommand.removeListener(_onAcessar);
    _vm.cancelarCommand.removeListener(_onPedido);
    super.dispose();
  }

  /// Erro ao abrir um contato ou endereço (mapa) fora do app: SnackBar.
  void _onAcessar() {
    if (!mounted) return;
    for (final Command command in [_vm.acessarCommand, _vm.mapaCommand]) {
      if (command.error) {
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
      } else if (command.completed) {
        command.clearResult();
      }
    }
  }

  /// Desistência do pedido: sucesso e erro em SnackBar. (Pedido e mensagem à liderança mostram o erro no próprio
  /// sheet, que só fecha se der certo: ver [_executarNoSheet].)
  void _onPedido() {
    if (!mounted) return;
    for (final (Command command, sucesso) in [(_vm.cancelarCommand, 'solicitacaoCancelada')]) {
      if (command.error) {
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        _snack(mensagem);
      } else if (command.completed) {
        command.clearResult();
        _snack(sucesso);
      }
    }
  }

  void _snack(String chave) => ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(chave))));

  /// Copia o [texto] e confirma em SnackBar.
  Future<void> _copiar(String texto) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (mounted) _snack('copiadoAreaTransferencia');
  }

  /// Botão de ação de uma linha do detalhe, com tooltip: ícone de [kIconeAcao] e área de toque de 36.
  Widget _botao(String chaveIcone, IconData fallback, String tooltip, VoidCallback? onPressed, {Key? key}) =>
      IconButton(
        key: key,
        tooltip: tooltip,
        iconSize: kIconeAcao,
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
        onPressed: onPressed,
        icon: _icone(
          chaveIcone,
          fallback,
          size: kIconeAcao,
          color: onPressed == null ? null : Theme.of(context).colorScheme.primary,
        ),
      );

  /// Tamanho dos ícones dos botões de ação (ligar, WhatsApp, e-mail, link, mapa e copiar).
  static const kIconeAcao = 18.0;

  /// Executa [command] com [argumento] a partir de um sheet aberto e devolve a chave do erro (nula se deu certo),
  /// para o sheet mostrar no campo, sem fechar. O resultado é consumido aqui (não vira SnackBar).
  static Future<String?> _executarNoSheet<A>(Command1<void, A> command, A argumento) async {
    await command.execute(argumento);
    final erro = command.error ? ComunidadeView.mensagemErro(command.result) : null;
    command.clearResult();
    return erro;
  }

  Future<void> _pedirParaEntrar() async {
    final comuId = widget.comunidade.comuId;
    final enviado = await SolicitarEntradaSheet.show(
      context,
      viewModel: _vm,
      comuNome: widget.comunidade.comuNome,
      enviar: (mensagem) => _executarNoSheet(_vm.solicitarCommand, (comuId, mensagem)),
    );
    if (enviado == true && mounted) _snack('solicitacaoEnviada');
  }

  Future<void> _enviarMensagem(ComunidadeHumanogramaModel pessoa) async {
    // A confirmação aparece no próprio sheet (um SnackBar ficaria atrás deste detalhe).
    await MensagemLiderancaSheet.show(
      context,
      viewModel: _vm,
      pessoa: pessoa,
      comuNome: widget.comunidade.comuNome,
      enviar: (texto) => _executarNoSheet(_vm.mensagemLiderancaCommand, (pessoa, texto)),
    );
  }

  /// Situação do usuário na comunidade e a ação possível (pedir, pedir de novo ou desistir).
  /// Agenda de eventos da comunidade: fecha o detalhe e abre a tela (membros veem todos; os demais, os públicos).
  Widget _eventos(BuildContext context, AppLocalizations strings) {
    final comunidade = widget.comunidade;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          key: const Key('eventosComunidade'),
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.of(context).pop();
            router.push(ComunidadeEventoView.caminho(comunidade.comuId, comunidade.comuNome));
          },
          icon: _icone(ComunidadeEventoView.icone, Icons.event_outlined, size: kIconeAcao),
          label: Text(strings.translate('eventos')),
        ),
      ),
    );
  }

  Widget _participacao(BuildContext context, AppLocalizations strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final comuId = widget.comunidade.comuId;
    final participacao = _vm.participacaoDe == comuId ? _vm.participacao : null;
    final ocupado = _vm.participacaoOcupada;
    if (participacao == null) {
      if (!ocupado) return const SizedBox.shrink();
      return const Padding(padding: EdgeInsets.only(top: 12), child: LinearProgressIndicator());
    }

    Widget linha(String chaveIcone, IconData fallback, String texto, {Color? cor}) => Row(
      children: [
        _icone(chaveIcone, fallback, size: 20, color: cor ?? scheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(texto, style: textTheme.bodyMedium)),
      ],
    );

    final pedir = FilledButton.icon(
      key: const ValueKey('pedirParaEntrar'),
      onPressed: ocupado ? null : _pedirParaEntrar,
      icon: _icone(ComunidadeDetalheDialog.iconePedir, Icons.person_add_alt, color: scheme.onPrimary),
      label: Text(
        strings.translate(
          participacao.situacao == ParticipacaoSituacao.recusada ? 'pedirNovamente' : 'pedirParaEntrar',
        ),
      ),
    );

    final conteudo = switch (participacao.situacao) {
      ParticipacaoSituacao.criador => linha(
        ComunidadeDetalheDialog.iconeParticipa,
        Icons.verified_user_outlined,
        strings.translate('voceCriouComunidade'),
      ),
      ParticipacaoSituacao.membro => linha(
        ComunidadeDetalheDialog.iconeParticipa,
        Icons.how_to_reg_outlined,
        strings.translate('voceParticipaComunidade'),
      ),
      ParticipacaoSituacao.pendente => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          linha(ComunidadeDetalheDialog.iconePendente, Icons.schedule, strings.translate('pedidoEnviadoAguardando')),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: const ValueKey('desistirDoPedido'),
              onPressed: ocupado || participacao.csolId == null
                  ? null
                  : () => _vm.cancelarCommand.execute((comuId, participacao.csolId!)),
              child: Text(strings.translate('desistirDoPedido')),
            ),
          ),
        ],
      ),
      ParticipacaoSituacao.recusada => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          linha(
            ComunidadeDetalheDialog.iconePendente,
            Icons.schedule,
            strings.translate('pedidoRecusadoAnterior'),
            cor: scheme.error,
          ),
          const SizedBox(height: 8),
          pedir,
        ],
      ),
      ParticipacaoSituacao.livre => pedir,
    };

    return Padding(padding: const EdgeInsets.only(top: 12), child: conteudo);
  }

  static Widget _icone(String chave, IconData fallback, {Color? color, double? size}) =>
      ComunidadeView.icone(chave, fallback, color: color, size: size);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final comunidade = widget.comunidade;

    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.mensagemLiderancaCommand]),
      builder: (context, _) {
        final detalhe = _vm.detalheDe == comunidade.comuId ? _vm.detalhe : null;
        if (detalhe == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final estrutura = detalhe.lideranca == null ? null : ComunidadeListaUseCase.hierarquia(detalhe.lideranca!);
        final subordinados = estrutura == null
            ? const <int, int>{}
            : ComunidadeListaUseCase.subordinadosDiretos(estrutura);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _membros(context, strings, detalhe.membrosAtivos),
            _participacao(context, strings),
            _eventos(context, strings),
            if (widget.criarImagens case final criar?)
              ComunidadeImagensSecao(comuId: comunidade.comuId, criar: criar, onAlterada: widget.onImagensAlteradas),
            _secao(
              context,
              strings,
              titulo: 'enderecos',
              icone: ComunidadeDetalheDialog.iconeEndereco,
              fallback: Icons.place_outlined,
              itens: detalhe.enderecos,
              vazio: 'nenhumEnderecoCadastrado',
              item: (e) => _endereco(context, e as ComunidadeEnderecoModel),
            ),
            _secao(
              context,
              strings,
              titulo: 'contatos',
              icone: ComunidadeDetalheDialog.iconeContato,
              fallback: Icons.contact_phone_outlined,
              itens: detalhe.contatos,
              vazio: 'nenhumContatoCadastrado',
              item: (c) => _contato(context, strings, c as ComunidadeContatoModel),
            ),
            _secao(
              context,
              strings,
              titulo: 'lideranca',
              icone: ComunidadeDetalheDialog.iconeLideranca,
              fallback: Icons.account_tree_outlined,
              itens: estrutura == null ? null : ComunidadeListaUseCase.visiveis(estrutura, _recolhidos),
              vazio: 'nenhumaLiderancaCadastrada',
              item: (n) => _pessoa(context, n as LiderancaNo, subordinados[n.pessoa.chumId] ?? 0),
            ),
            DialogSheet.acoes([
              if (widget.denunciaViewModel != null)
                TextButton.icon(
                  key: const Key('denunciarComunidade'),
                  onPressed: () => DenunciaSheet.denunciar(
                    context,
                    viewModel: widget.denunciaViewModel!,
                    tipo: ModeracaoTipo.comunidade,
                    refId: comunidade.comuId,
                  ),
                  icon: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.error),
                  label: Text(
                    strings.translate('denunciar'),
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ),
              TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(strings.translate('fechar'))),
            ]),
          ],
        );
      },
    );
  }

  Widget _titulo(BuildContext context, String texto, String icone, IconData fallback) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 4),
      child: Row(
        children: [
          _icone(icone, fallback, size: 20, color: scheme.primary),
          const SizedBox(width: 8),
          Text(texto, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: scheme.primary)),
        ],
      ),
    );
  }

  Widget _aviso(BuildContext context, String texto) => Padding(
    padding: const EdgeInsets.only(left: 28, top: 2),
    child: Text(
      texto,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );

  Widget _membros(BuildContext context, AppLocalizations strings, int? ativos) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          _icone(ComunidadeDetalheDialog.iconeMembros, Icons.people_outline, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              ativos == null
                  ? '${strings.translate('membrosAtivos')}: ${strings.translate('naoFoiPossivelCarregar')}'
                  : '${strings.translate('membrosAtivos')}: $ativos',
            ),
          ),
        ],
      ),
    );
  }

  Widget _secao(
    BuildContext context,
    AppLocalizations strings, {
    required String titulo,
    required String icone,
    required IconData fallback,
    required List<Object>? itens,
    required String vazio,
    required Widget Function(Object) item,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titulo(context, strings.translate(titulo), icone, fallback),
        if (itens == null)
          _aviso(context, strings.translate('naoFoiPossivelCarregar'))
        else if (itens.isEmpty)
          _aviso(context, strings.translate(vazio))
        else
          for (final i in itens) item(i),
      ],
    );
  }

  Widget _endereco(BuildContext context, ComunidadeEnderecoModel endereco) {
    final linhas = _vm.linhasDoEndereco(endereco);
    final scheme = Theme.of(context).colorScheme;
    final secundario = Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant);
    final strings = AppLocalizations.of(context);
    final abrirMapa = _vm.temMapa(endereco) && !_vm.mapaCommand.running
        ? () => _vm.mapaCommand.execute(endereco)
        : null;
    void copiar() => _copiar(_vm.enderecoCompleto(endereco));
    return InkWell(
      key: ValueKey('detalheEnderecoMapa${endereco.cendId}'),
      borderRadius: BorderRadius.circular(8),
      onTap: abrirMapa,
      onLongPress: copiar,
      child: Padding(
        padding: const EdgeInsets.only(left: 28, top: 4, bottom: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    linhas.principal,
                    style: abrirMapa == null
                        ? null
                        : TextStyle(color: scheme.primary, decoration: TextDecoration.underline),
                  ),
                  if (linhas.local != null) Text(linhas.local!, style: secundario),
                  if (linhas.cep case final cep?)
                    Text('${strings.translate(linhas.rotuloCep)} $cep', style: secundario),
                ],
              ),
            ),
            if (_vm.temMapa(endereco))
              _botao(
                ComunidadeDetalheDialog.iconeMapa,
                Icons.map_outlined,
                strings.translate('abrirNoMapa'),
                abrirMapa,
                key: ValueKey('mapaEndereco${endereco.cendId}'),
              ),
            _botao(
              ComunidadeDetalheDialog.iconeCopiar,
              Icons.copy,
              strings.translate('copiar'),
              copiar,
              key: ValueKey('copiarEndereco${endereco.cendId}'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _contato(BuildContext context, AppLocalizations strings, ComunidadeContatoModel contato) {
    final scheme = Theme.of(context).colorScheme;
    final abrindo = _vm.acessarCommand.running;
    return Padding(
      padding: const EdgeInsets.only(left: 12),
      child: Column(
        children: [
          for (final (campo, valor) in _vm.preenchidos(contato))
            Builder(
              builder: (context) {
                final exibido = _vm.exibicao(campo, valor);
                final acao = _vm.acao(campo);
                final abrir = !abrindo && _vm.acessivel(campo, valor)
                    ? () => _vm.acessarCommand.execute((campo, valor))
                    : null;
                return ListTile(
                  key: ValueKey('contato${contato.cconId}_${campo.name}'),
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  contentPadding: const EdgeInsets.only(left: 4),
                  leading: _icone(campo.icone, Icons.contact_page_outlined, size: 20, color: scheme.primary),
                  title: Text(
                    exibido,
                    overflow: TextOverflow.ellipsis,
                    style: abrir == null
                        ? null
                        : TextStyle(color: scheme.primary, decoration: TextDecoration.underline),
                  ),
                  subtitle: Text(strings.translate(campo.rotulo)),
                  onTap: abrir,
                  onLongPress: () => _copiar(exibido),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_vm.acessivel(campo, valor))
                        _botao(
                          acao.icone,
                          Icons.open_in_new,
                          strings.translate(acao.rotulo),
                          abrir,
                          key: ValueKey('acaoContato${contato.cconId}_${campo.name}'),
                        ),
                      _botao(
                        ComunidadeDetalheDialog.iconeCopiar,
                        Icons.copy,
                        strings.translate('copiar'),
                        () => _copiar(exibido),
                        key: ValueKey('copiarContato${contato.cconId}_${campo.name}'),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  /// Pessoa da liderança ([LiderancaCard]: nome e cargo, ligada ao superior), com o botão de recolher/expandir os
  /// subordinados e o de "Enviar mensagem" (menos para o próprio usuário).
  Widget _pessoa(BuildContext context, LiderancaNo no, int subordinados) {
    final pessoa = no.pessoa;
    final cargo = pessoa.chcaCargo?.trim();
    final strings = AppLocalizations.of(context);
    final recolhido = _recolhidos.contains(pessoa.chumId);
    return LiderancaCard(
      no: no,
      margem: 0,
      subtitulo: [if (cargo != null && cargo.isNotEmpty) cargo],
      subordinados: subordinados,
      recolhido: recolhido,
      onAlternarRecolhido: switch (pessoa.chumId) {
        null => null,
        final id => () => setState(() {
          if (!_recolhidos.remove(id)) _recolhidos.add(id);
        }),
      },
      acoes: [
        if (_vm.podeEnviarMensagem(pessoa))
          _botao(
            MensagemLiderancaSheet.icone,
            Icons.message_outlined,
            strings.translate('enviarMensagem'),
            _vm.mensagemLiderancaCommand.running ? null : () => _enviarMensagem(pessoa),
            key: ValueKey('mensagemLideranca${pessoa.chumId}'),
          ),
      ],
    );
  }
}

/// Topo do detalhe (título do sheet): ícone do tipo, nome, tipo e denominação.
class _Cabecalho extends StatelessWidget {
  const _Cabecalho({required this.viewModel, required this.comunidade});

  final ComunidadeListaViewmodel viewModel;
  final ComunidadeLocalModel comunidade;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final descricao = viewModel.descricao(comunidade);
    return Row(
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
              Text(comunidade.comuNome, style: textTheme.titleLarge),
              if (descricao != null)
                Text(descricao, style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ),
        ),
      ],
    );
  }
}
