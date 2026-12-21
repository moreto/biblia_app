import 'package:app/config/aviso_plano.dart';
import 'package:app/config/command.dart';
import 'package:app/config/icons_map.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:service/service.dart';

import '../../../../data/model/comunidade/comunidade_contato_model.dart';
import '../../../../data/model/comunidade/comunidade_endereco_model.dart';
import '../../../../data/model/comunidade/comunidade_model.dart';
import '../../../../data/model/comunidade/comunidade_usuario_model.dart';
import '../../comunidade_contato/ui/comunidade_contato_view.dart';
import '../../comunidade_contato/ui/comunidade_contato_viewmodel.dart';
import '../../comunidade_contato/ui/widgets/comunidade_contato_form_dialog.dart';
import '../../comunidade_endereco/ui/comunidade_endereco_view.dart';
import '../../comunidade_endereco/ui/comunidade_endereco_viewmodel.dart';
import '../../comunidade_endereco/ui/widgets/comunidade_endereco_form_dialog.dart';
import '../../../../data/model/comunidade/comunidade_humanograma_model.dart';
import '../../comunidade_humanograma/ui/comunidade_humanograma_view.dart';
import '../../comunidade_humanograma/ui/comunidade_humanograma_viewmodel.dart';
import '../../comunidade_humanograma/ui/widgets/comunidade_humanograma_form_dialog.dart';
import '../../comunidade_usuario/ui/comunidade_usuario_view.dart';
import '../../comunidade_usuario/ui/comunidade_usuario_viewmodel.dart';
import '../../comunidade_usuario/ui/widgets/comunidade_usuario_adicionar_dialog.dart';
import '../../../../routing/routes.dart';
import '../../comunidade_evento/ui/comunidade_evento_aba_viewmodel.dart';
import '../../comunidade_evento/ui/comunidade_evento_view.dart';
import '../../comunidade_evento/ui/widgets/comunidade_eventos_tab.dart';
import '../../comunidade_imagem/ui/comunidade_imagem_viewmodel.dart';
import '../../comunidade_imagem/ui/widgets/comunidade_imagens_secao.dart';
import '../use_case/comunidade_usecase.dart';
import 'comunidade_viewmodel.dart';
import 'widgets/comunidade_form_dialog.dart';
import 'widgets/minhas_comunidades_tab.dart';

/// Comunidades, em abas ([ComunidadeAba]):
/// - "Minhas comunidades" ([MinhasComunidadesTab]): comunidades cadastradas pelo usuário
///   (`/v1/comunidade/usuario/:usuaId`), com tipo e denominação (`/v1/comunidade-tipo` e
///   `/v1/comunidade-denominacao`).
/// - "Endereços" ([ComunidadeEnderecoView]): endereços da comunidade selecionada no topo da aba
///   (`/v1/comunidade-endereco`), carregados na primeira vez que a aba é aberta e de novo depois que as comunidades
///   mudam. "Endereços" no menu de uma comunidade abre a aba com ela selecionada.
/// - "Contatos" ([ComunidadeContatoView]): contatos da comunidade selecionada no topo da aba
///   (`/v1/comunidade-contato`), com as mesmas regras de carregamento e seleção da aba "Endereços"; "Contatos" no
///   menu de uma comunidade abre a aba com ela selecionada. Tocar num campo do contato abre o discador, o WhatsApp,
///   o e-mail ou o navegador (erro em SnackBar).
/// - "Liderança" ([ComunidadeHumanogramaView]): humanograma (pessoas e cargos) da comunidade selecionada no topo da
///   aba (`/v1/comunidade-humanograma`, cargos de `/v1/comunidade-humanograma-cargo`), com as mesmas regras de
///   carregamento e seleção; "Liderança" no menu de uma comunidade abre a aba com ela selecionada.
/// - "Participantes" ([ComunidadeUsuarioView]): usuários vinculados à comunidade selecionada no topo da aba
///   (`/v1/comunidade-usuario`), com as mesmas regras de carregamento e seleção; "Participantes" no menu de uma
///   comunidade abre a aba com ela selecionada. O menu de cada usuário ativa/desativa e remove (com confirmação).
///
/// AppBar: tema, orientação e atualizar (recarrega a aba aberta). Erro numa atualização aparece em SnackBar e
/// mantém a lista; o do primeiro carregamento fica na aba.
///
/// Cadastro (`POST`, `PUT` e `DELETE /v1/comunidade`): o botão "Nova comunidade", na parte inferior (na aba
/// "Minhas comunidades"), abre o [ComunidadeFormDialog]; tocar no card ou "Editar" no menu dele abre o mesmo
/// formulário preenchido; "Excluir" pede confirmação. Sucesso mostra SnackBar e recarrega a lista; erro abre o
/// aviso de erro. Na aba "Endereços", o botão inferior vira "Novo endereço" (endereço da comunidade selecionada,
/// [ComunidadeEnderecoFormDialog]) e editar/excluir funcionam do mesmo jeito (`/v1/comunidade-endereco`); na aba
/// "Contatos", vira "Novo contato" ([ComunidadeContatoFormDialog], `/v1/comunidade-contato`); na aba "Liderança",
/// vira "Adicionar à liderança" ([ComunidadeHumanogramaFormDialog]); na aba "Participantes",
/// vira "Adicionar usuário" ([ComunidadeUsuarioAdicionarDialog], busca em `/v1/usuario/busca`).
///
/// Para uma nova aba: valor em [ComunidadeAba], comando no viewmodel, widget em `widgets/` e casos em
/// [_conteudo] e [_comandoDa].
///
/// Ícones (em [IconsMap.mdiIcons]): [iconeComunidade], [iconeAtualizar], [iconeAdicionar], [iconeAcoes],
/// [iconeEditar], [iconeExcluir] e o [ComunidadeAba.icone] de cada aba.
class ComunidadeView extends StatefulWidget {
  const ComunidadeView({
    super.key,
    required this.viewModel,
    required this.enderecoViewModel,
    required this.contatoViewModel,
    required this.humanogramaViewModel,
    required this.usuarioViewModel,
    this.eventoAbaViewModel,
    this.criarImagens,
  });

  final ComunidadeViewmodel viewModel;

  /// Aba "Endereços".
  final ComunidadeEnderecoViewmodel enderecoViewModel;

  /// Aba "Contatos".
  final ComunidadeContatoViewmodel contatoViewModel;

  /// Aba "Liderança".
  final ComunidadeHumanogramaViewmodel humanogramaViewModel;

  /// Aba "Participantes".
  final ComunidadeUsuarioViewmodel usuarioViewModel;

  /// Aba "Eventos" (agenda da comunidade escolhida); nula esconde a aba.
  final ComunidadeEventoAbaViewmodel? eventoAbaViewModel;

  /// "Imagens" no menu da comunidade ([ComunidadeImagensSecao]); nulo esconde o item.
  final CriarComunidadeImagens? criarImagens;

  /// Ícone de cada comunidade e da lista vazia.
  static const iconeComunidade = 'church';
  static const iconeAtualizar = 'refresh';
  static const iconeAdicionar = 'plus';
  static const iconeAcoes = 'dots-vertical';
  static const iconeEditar = 'pencil-outline';
  static const iconeExcluir = 'delete-outline';

  /// "Participantes" no menu da comunidade (abre a aba "Participantes").
  static const iconeUsuarios = 'account-multiple-outline';

  /// Ícone de [IconsMap.mdiIcons] pela chave; usa [fallback] se a chave não estiver mapeada.
  static Widget icone(String chave, IconData fallback, {Color? color, double? size}) =>
      Icon(IconsMap.mdiIcons[chave] ?? fallback, color: color, size: size);

  /// Ícone da comunidade: o do tipo ([chave], vindo da API em `ctip_icone`), se estiver em [IconsMap.mdiIcons];
  /// senão o padrão [iconeComunidade].
  static Widget iconeDaComunidade(String? chave, {Color? color, double? size}) => Icon(
    IconsMap.mdiIcons[chave] ?? IconsMap.mdiIcons[iconeComunidade] ?? Icons.groups_outlined,
    color: color,
    size: size,
  );

  /// Mensagem (chave de tradução) do erro do comando.
  static String mensagemErro(Result? result) {
    if (result case Error(error: final exception)) {
      if (exception is HandledException) return exception.message;
      if (exception is HttpServiceException) return exception.message ?? kDefaultAppError;
    }
    return kDefaultAppError;
  }

  @override
  State<ComunidadeView> createState() => _ComunidadeViewState();
}

class _ComunidadeViewState extends State<ComunidadeView> with SingleTickerProviderStateMixin {
  ComunidadeViewmodel get _vm => widget.viewModel;
  ComunidadeEnderecoViewmodel get _enderecoVm => widget.enderecoViewModel;
  ComunidadeContatoViewmodel get _contatoVm => widget.contatoViewModel;
  ComunidadeHumanogramaViewmodel get _humanogramaVm => widget.humanogramaViewModel;
  ComunidadeUsuarioViewmodel get _usuarioVm => widget.usuarioViewModel;

  ComunidadeEventoAbaViewmodel? get _eventoVm => widget.eventoAbaViewModel;

  /// Abas mostradas: as do use case, sem "Eventos" quando a tela não recebeu o viewmodel dela.
  late final List<ComunidadeAba> _abas = [
    for (final aba in _vm.abas)
      if (aba != ComunidadeAba.eventos || widget.eventoAbaViewModel != null) aba,
  ];

  late final TabController _tabs = TabController(length: _abas.length, vsync: this);

  /// Comandos das abas; o erro de uma atualização vira SnackBar.
  List<Command> _comandos(ComunidadeView view) => [
    view.viewModel.minhasCommand,
    view.viewModel.salvarCommand,
    view.viewModel.excluirCommand,
    view.enderecoViewModel.carregarCommand,
    view.enderecoViewModel.selecionarCommand,
    view.enderecoViewModel.salvarCommand,
    view.enderecoViewModel.excluirCommand,
    view.contatoViewModel.carregarCommand,
    view.contatoViewModel.selecionarCommand,
    view.contatoViewModel.salvarCommand,
    view.contatoViewModel.excluirCommand,
    view.contatoViewModel.acessarCommand,
    view.enderecoViewModel.mapaCommand,
    view.humanogramaViewModel.carregarCommand,
    view.humanogramaViewModel.selecionarCommand,
    view.humanogramaViewModel.salvarCommand,
    view.humanogramaViewModel.excluirCommand,
    view.usuarioViewModel.carregarCommand,
    view.usuarioViewModel.selecionarCommand,
    view.usuarioViewModel.adicionarCommand,
    view.usuarioViewModel.ativarCommand,
    view.usuarioViewModel.removerCommand,
    view.usuarioViewModel.responderCommand,
  ];

  @override
  void initState() {
    super.initState();
    for (final command in _comandos(widget)) {
      command.addListener(_onResult);
    }
    _tabs.addListener(_onAba);
    _onAba();
  }

  @override
  void didUpdateWidget(covariant ComunidadeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    for (final command in _comandos(oldWidget)) {
      command.removeListener(_onResult);
    }
    for (final command in _comandos(widget)) {
      command.addListener(_onResult);
    }
  }

  @override
  void dispose() {
    for (final command in _comandos(widget)) {
      command.removeListener(_onResult);
    }
    _tabs
      ..removeListener(_onAba)
      ..dispose();
    super.dispose();
  }

  /// Abas com carregamento sob demanda carregam ao serem abertas.
  void _onAba() {
    switch (_abas[_tabs.index]) {
      case ComunidadeAba.minhas:
        break;
      case ComunidadeAba.enderecos:
        _enderecoVm.abrir();
      case ComunidadeAba.contatos:
        _contatoVm.abrir();
      case ComunidadeAba.lideranca:
        _humanogramaVm.abrir();
      case ComunidadeAba.usuarios:
        _usuarioVm.abrir();
      case ComunidadeAba.eventos:
        final minhas = _vm.minhas;
        if (minhas != null) _eventoVm?.abrir(minhas);
    }
  }

  void _onResult() {
    if (!mounted) return;
    _onResponderPedido();

    // Atualização da lista: só o erro com lista já carregada vira SnackBar; o do primeiro carregamento fica na aba.
    final minhas = _vm.minhasCommand;
    if (minhas.error && _vm.minhas != null) {
      final mensagem = ComunidadeView.mensagemErro(minhas.result);
      minhas.clearResult();
      _mostrarMensagem(mensagem);
    }

    // Atualização dos endereços/contatos/liderança/usuários e troca de comunidade: mesma regra.
    for (final (command, carregado) in [
      (_enderecoVm.carregarCommand, _enderecoVm.comunidades != null),
      (_enderecoVm.selecionarCommand, _enderecoVm.comunidades != null),
      (_contatoVm.carregarCommand, _contatoVm.comunidades != null),
      (_contatoVm.selecionarCommand, _contatoVm.comunidades != null),
      (_humanogramaVm.carregarCommand, _humanogramaVm.comunidades != null),
      (_humanogramaVm.selecionarCommand, _humanogramaVm.comunidades != null),
      (_usuarioVm.carregarCommand, _usuarioVm.comunidades != null),
      (_usuarioVm.selecionarCommand, _usuarioVm.comunidades != null),
    ]) {
      if (command.error && carregado) {
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        _mostrarMensagem(mensagem);
      }
    }

    // Abrir contato ou endereço (mapa) fora do app: só o erro, em SnackBar.
    for (final Command acessar in [_contatoVm.acessarCommand, _enderecoVm.mapaCommand]) {
      if (acessar.error) {
        final mensagem = ComunidadeView.mensagemErro(acessar.result);
        acessar.clearResult();
        _mostrarMensagem(mensagem);
      } else if (acessar.completed) {
        acessar.clearResult();
      }
    }

    // Gravação e exclusão (comunidades, endereços, contatos, liderança e usuários): sucesso em SnackBar, erro no aviso
    // de erro. Mudança nas comunidades faz as abas "Endereços", "Contatos", "Liderança" e "Participantes" recarregarem na
    // próxima abertura.
    for (final (command, sucesso, comunidade) in [
      (_vm.salvarCommand, 'registroSalvo', true),
      (_vm.excluirCommand, 'registroExcluido', true),
      (_enderecoVm.salvarCommand, 'registroSalvo', false),
      (_enderecoVm.excluirCommand, 'registroExcluido', false),
      (_contatoVm.salvarCommand, 'registroSalvo', false),
      (_contatoVm.excluirCommand, 'registroExcluido', false),
      (_humanogramaVm.salvarCommand, 'registroSalvo', false),
      (_humanogramaVm.excluirCommand, 'registroExcluido', false),
      (_usuarioVm.adicionarCommand, 'registroSalvo', false),
      (_usuarioVm.ativarCommand, 'registroSalvo', false),
      (_usuarioVm.removerCommand, 'registroExcluido', false),
    ]) {
      if (command.error) {
        final limite = AvisoPlano.doResultado(command.result);
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        if (limite != null) {
          _mostrarLimite(limite);
        } else {
          _mostrarErro(mensagem);
        }
      } else if (command.completed) {
        command.clearResult();
        if (comunidade) {
          _enderecoVm.invalidar();
          _contatoVm.invalidar();
          _humanogramaVm.invalidar();
          _usuarioVm.invalidar();
        }
        _mostrarMensagem(sucesso);
      }
    }
  }

  /// Resposta a um pedido para entrar: sucesso ("aprovado"/"recusado") em SnackBar, erro no aviso de erro.
  void _onResponderPedido() {
    final responder = _usuarioVm.responderCommand;
    if (responder.error) {
      final limite = AvisoPlano.doResultado(responder.result);
      final mensagem = ComunidadeView.mensagemErro(responder.result);
      responder.clearResult();
      if (limite != null) {
        _mostrarLimite(limite);
      } else {
        _mostrarErro(mensagem);
      }
    } else if (responder.completed) {
      final aprovada = (responder.result as Ok<bool>).value;
      responder.clearResult();
      _vm.atualizarPedidos();
      _mostrarMensagem(_usuarioVm.mensagemResposta(aprovada: aprovada));
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  /// Limite do plano: comunidades criadas (plano do usuário) ou membros e liderança (plano da comunidade
  /// selecionada na aba, que "Ver planos" abre).
  void _mostrarLimite(LimitePlano limite) {
    final comuId = limite.recurso == 'lideranca'
        ? _humanogramaVm.selecionada?.comunidade.comuId
        : _usuarioVm.selecionada?.comunidade.comuId;
    AvisoPlano.mostrar(context, limite, comuId: comuId);
  }

  /// Plano da comunidade (cobrado à parte), pelo menu da comunidade em "Minhas comunidades".
  void _verPlano(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId != null) context.push('${Routes.planoComunidade}/$comuId');
  }

  /// Agenda de eventos da comunidade, pelo menu da comunidade em "Minhas comunidades": abre a aba "Eventos" com
  /// ela escolhida (sem a aba, a tela de eventos).
  void _verEventos(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId == null) return;
    final eventos = _eventoVm;
    if (eventos == null) {
      context.push(ComunidadeEventoView.caminho(comuId, comunidade.comuNome));
      return;
    }
    eventos.selecionar(comuId, comunidade.comuNome);
    _tabs.animateTo(_abas.indexOf(ComunidadeAba.eventos));
  }

  /// Imagens da comunidade, pelo menu dela em "Minhas comunidades".
  void _verImagens(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    final criar = widget.criarImagens;
    if (comuId == null || criar == null) return;
    ComunidadeImagensSecao.show(context, comuId: comuId, comuNome: comunidade.comuNome, criar: criar);
  }

  void _mostrarErro(String mensagem) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('error'),
        titleButtonPrimary: strings.translate('ok'),
        isDismissible: false,
        description: strings.translate(mensagem),
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  // ações

  Future<void> _editar([ComunidadeModel? comunidade]) async {
    final result = await ComunidadeFormDialog.show(
      context,
      tipos: _vm.tipos,
      denominacoes: _vm.denominacoes,
      validar: _vm.validar,
      nomeMax: _vm.nomeMax,
      comunidade: comunidade,
    );
    if (result != null) _vm.salvarCommand.execute(result);
  }

  void _excluir(ComunidadeModel comunidade) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: '${comunidade.comuNome}\n\n${strings.translate('confirmarExclusaoComunidade')}',
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _vm.excluirCommand.execute(comunidade);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  /// Abre a aba "Endereços" com a [comunidade] selecionada.
  void _verEnderecos(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId == null) return;
    _enderecoVm.selecionar(comuId);
    _tabs.animateTo(_abas.indexOf(ComunidadeAba.enderecos));
  }

  /// Abre a aba "Contatos" com a [comunidade] selecionada.
  void _verContatos(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId == null) return;
    _contatoVm.selecionar(comuId);
    _tabs.animateTo(_abas.indexOf(ComunidadeAba.contatos));
  }

  /// Abre a aba "Liderança" com a [comunidade] selecionada.
  void _verLideranca(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId == null) return;
    _humanogramaVm.selecionar(comuId);
    _tabs.animateTo(_abas.indexOf(ComunidadeAba.lideranca));
  }

  /// Abre a aba "Participantes" com a [comunidade] selecionada.
  void _verUsuarios(ComunidadeModel comunidade) {
    final comuId = comunidade.comuId;
    if (comuId == null) return;
    _usuarioVm.selecionar(comuId);
    _tabs.animateTo(_abas.indexOf(ComunidadeAba.usuarios));
  }

  /// Inclui (sem [endereco]) ou altera endereço da comunidade selecionada na aba "Endereços".
  Future<void> _editarEndereco([ComunidadeEnderecoModel? endereco]) async {
    final comunidade = _enderecoVm.selecionada?.comunidade;
    final comuId = endereco?.comuId ?? comunidade?.comuId;
    if (comuId == null) return;
    final result = await ComunidadeEnderecoFormDialog.show(
      context,
      comuId: comuId,
      comunidadeNome: comunidade?.comuNome ?? '',
      paises: _enderecoVm.paises,
      estados: _enderecoVm.estados,
      municipios: _enderecoVm.municipios,
      validar: _enderecoVm.validar,
      limites: _enderecoVm.limites,
      endereco: endereco,
    );
    if (result != null) _enderecoVm.salvarCommand.execute(result);
  }

  void _excluirEndereco(ComunidadeEnderecoModel endereco) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: '${_enderecoVm.linhaPrincipal(endereco)}\n\n${strings.translate('confirmarExclusaoEndereco')}',
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _enderecoVm.excluirCommand.execute(endereco);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  /// Inclui (sem [contato]) ou altera contato da comunidade selecionada na aba "Contatos".
  Future<void> _editarContato([ComunidadeContatoModel? contato]) async {
    final comunidade = _contatoVm.selecionada?.comunidade;
    final comuId = contato?.comuId ?? comunidade?.comuId;
    if (comuId == null) return;
    final result = await ComunidadeContatoFormDialog.show(
      context,
      comuId: comuId,
      comunidadeNome: comunidade?.comuNome ?? '',
      validar: _contatoVm.validar,
      validarCampo: _contatoVm.validarCampo,
      contato: contato,
    );
    if (result != null) _contatoVm.salvarCommand.execute(result);
  }

  void _excluirContato(ComunidadeContatoModel contato) {
    final strings = AppLocalizations.of(context);
    final resumo = [
      for (final (campo, valor) in _contatoVm.preenchidos(contato).take(2)) _contatoVm.exibicao(campo, valor),
    ].join('\n');
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: '$resumo\n\n${strings.translate('confirmarExclusaoContato')}',
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _contatoVm.excluirCommand.execute(contato);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  /// Inclui (sem [pessoa]) ou altera pessoa da liderança da comunidade selecionada na aba "Liderança".
  Future<void> _editarLideranca([ComunidadeHumanogramaModel? pessoa]) async {
    final comunidade = _humanogramaVm.selecionada?.comunidade;
    final comuId = pessoa?.comuId ?? comunidade?.comuId;
    if (comuId == null) return;
    final result = await ComunidadeHumanogramaFormDialog.show(
      context,
      comuId: comuId,
      comunidadeNome: comunidade?.comuNome ?? '',
      cargos: _humanogramaVm.cargos,
      validar: _humanogramaVm.validar,
      buscar: (texto) => _humanogramaVm.buscar(texto, editando: pessoa),
      buscaMinimo: _humanogramaVm.buscaMinimo,
      superiores: _humanogramaVm.superioresPara(pessoa),
      eu: _humanogramaVm.eu(editando: pessoa),
      pessoa: pessoa,
    );
    if (result != null) _humanogramaVm.salvarCommand.execute(result);
  }

  void _excluirLideranca(ComunidadeHumanogramaModel pessoa) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: '${pessoa.nome}\n\n${strings.translate('confirmarExclusaoLideranca')}',
        titleButtonPrimary: strings.translate('excluir'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _humanogramaVm.excluirCommand.execute(pessoa);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  /// Adiciona usuário à comunidade selecionada na aba "Participantes".
  Future<void> _adicionarUsuario() async {
    final comunidade = _usuarioVm.selecionada?.comunidade;
    if (comunidade == null) return;
    await ComunidadeUsuarioAdicionarDialog.show(context, viewModel: _usuarioVm, comunidadeNome: comunidade.comuNome);
  }

  void _removerUsuario(ComunidadeUsuarioModel membro) {
    final strings = AppLocalizations.of(context);
    final nome = _usuarioVm.nomeExibicao(udetNome: membro.udetNome, udetUsuario: membro.udetUsuario) ?? '';
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('confirmarExclusao'),
        description: '$nome\n\n${strings.translate('confirmarRemocaoUsuario')}',
        titleButtonPrimary: strings.translate('remover'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          _usuarioVm.removerCommand.execute(membro);
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  // layout

  /// Botão inferior da aba aberta: "Nova comunidade", "Novo endereço", "Novo contato", "Adicionar à liderança",
  /// "Adicionar usuário" ou "Novo evento" (só para quem gerencia a agenda).
  ViewBottomAction _botaoAdicionar(ComunidadeAba aba, AppLocalizations strings) {
    final icone = IconsMap.mdiIcons[ComunidadeView.iconeAdicionar] ?? Icons.add;
    return switch (aba) {
      ComunidadeAba.minhas => ViewBottomAction(
        text: strings.translate('novaComunidade'),
        icon: icone,
        isEnabled: _vm.minhas != null && !_vm.gravando,
        onPressed: () => _editar(),
      ),
      ComunidadeAba.enderecos => ViewBottomAction(
        text: strings.translate('novoEndereco'),
        icon: icone,
        isEnabled: _enderecoVm.selecionada != null && !_enderecoVm.ocupado,
        onPressed: () => _editarEndereco(),
      ),
      ComunidadeAba.contatos => ViewBottomAction(
        text: strings.translate('novoContato'),
        icon: icone,
        isEnabled: _contatoVm.selecionada != null && !_contatoVm.ocupado,
        onPressed: () => _editarContato(),
      ),
      ComunidadeAba.lideranca => ViewBottomAction(
        text: strings.translate('adicionarLideranca'),
        icon: icone,
        isEnabled: _humanogramaVm.selecionada != null && !_humanogramaVm.ocupado,
        onPressed: () => _editarLideranca(),
      ),
      ComunidadeAba.usuarios => ViewBottomAction(
        text: strings.translate('adicionarUsuario'),
        icon: IconsMap.mdiIcons[ComunidadeUsuarioAdicionarDialog.iconeAdicionar] ?? Icons.person_add_alt_outlined,
        isEnabled: _usuarioVm.selecionada != null && !_usuarioVm.ocupado,
        onPressed: _adicionarUsuario,
      ),
      ComunidadeAba.eventos => ComunidadeEventoPainel.botaoNovo(context, _eventoVm?.agenda),
    };
  }

  Command0 _comandoDa(ComunidadeAba aba) => switch (aba) {
    ComunidadeAba.minhas => _vm.minhasCommand,
    ComunidadeAba.enderecos => _enderecoVm.carregarCommand,
    ComunidadeAba.contatos => _contatoVm.carregarCommand,
    ComunidadeAba.lideranca => _humanogramaVm.carregarCommand,
    ComunidadeAba.usuarios => _usuarioVm.carregarCommand,
    ComunidadeAba.eventos => _eventoVm?.agenda?.carregarCommand ?? _vm.minhasCommand,
  };

  Widget _conteudo(ComunidadeAba aba) => switch (aba) {
    ComunidadeAba.minhas => MinhasComunidadesTab(
      viewModel: _vm,
      onEditar: _editar,
      onExcluir: _excluir,
      onEnderecos: _verEnderecos,
      onContatos: _verContatos,
      onLideranca: _verLideranca,
      onUsuarios: _verUsuarios,
      onPlano: _verPlano,
      onEventos: _verEventos,
      onImagens: widget.criarImagens == null ? null : _verImagens,
    ),
    ComunidadeAba.enderecos => ComunidadeEnderecoView(
      viewModel: _enderecoVm,
      onEditar: _editarEndereco,
      onExcluir: _excluirEndereco,
    ),
    ComunidadeAba.contatos => ComunidadeContatoView(
      viewModel: _contatoVm,
      onEditar: _editarContato,
      onExcluir: _excluirContato,
    ),
    ComunidadeAba.lideranca => ComunidadeHumanogramaView(
      viewModel: _humanogramaVm,
      onEditar: _editarLideranca,
      onExcluir: _excluirLideranca,
    ),
    ComunidadeAba.usuarios => ComunidadeUsuarioView(viewModel: _usuarioVm, onRemover: _removerUsuario),
    ComunidadeAba.eventos => ComunidadeEventosTab(viewModel: _eventoVm!, comunidades: _vm),
  };

  Widget _screen() {
    final strings = AppLocalizations.of(context);
    final abas = _abas;
    final aba = abas[_tabs.index];
    final atual = _comandoDa(aba);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.translate('comunidades')),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: strings.translate('atualizar'),
            onPressed: atual.running ? null : atual.execute,
            icon: ComunidadeView.icone(ComunidadeView.iconeAtualizar, Icons.refresh),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: [
            for (final aba in abas)
              Tab(
                icon: ComunidadeView.icone(aba.icone, Icons.groups_outlined),
                child: ListenableBuilder(
                  listenable: _vm,
                  builder: (context, _) {
                    final pedidos = aba == ComunidadeAba.usuarios ? _vm.totalPedidos : 0;
                    final rotulo = Text(strings.translate(aba.rotulo));
                    return pedidos == 0
                        ? rotulo
                        : Badge.count(count: pedidos, offset: const Offset(14, -6), child: rotulo);
                  },
                ),
              ),
          ],
        ),
      ),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: TabBarView(controller: _tabs, children: [for (final aba in abas) _conteudo(aba)]),
      // Pílula de ações flutuante, como na leitura: o conteúdo passa por trás, sem faixa de fundo no rodapé.
      extendBody: true,
      bottomNavigationBar: ViewBottomActions(
        optionButton2: _botaoAdicionar(aba, strings),
        backLabel: strings.translate('voltar'),
        hideActionsTooltip: strings.translate('ocultarAcoes'),
        showActionsTooltip: strings.translate('exibirAcoes'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _enderecoVm, _contatoVm, _humanogramaVm, _usuarioVm, ?_eventoVm, _tabs]),
      builder: (context, child) => _screen(),
    );
  }
}
