import 'package:app/config/aviso_plano.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:app/routing/routes.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/model/comunidade/comunidade_evento_model.dart';
import '../../comunidade/ui/comunidade_view.dart';
import '../use_case/comunidade_evento_usecase.dart';
import 'comunidade_evento_viewmodel.dart';
import 'widgets/evento_arquivos_secao.dart';
import 'widgets/evento_card.dart';
import 'widgets/evento_detalhe_sheet.dart';
import 'widgets/evento_form_dialog.dart';
import 'widgets/evento_presenca_sheet.dart';

/// Agenda de uma comunidade (`Routes.comunidadeEventos/:comuId`): pelo menu da comunidade em "Minhas comunidades",
/// pelo detalhe da comunidade ("Comunidades que participo" e "Encontrar comunidades") e pelo card "Próximos eventos"
/// da Dashboard.
///
/// - Resumo (membros): datas realizadas, próximas e check-ins.
/// - Próximas datas (da mais perto) e, recolhidas, as passadas (30 dias). Tocar abre o detalhe ([EventoDetalheSheet]).
///   De um evento diário, só a próxima data fica à mostra; as seguintes ficam recolhidas em "Outras datas".
/// - Quem gerencia (criador e liderança) tem "Novo evento" na pílula inferior ([EventoFormDialog]) e as ações da
///   liderança no detalhe. O limite de eventos ativos e o de arquivos por evento do plano da comunidade abrem o
///   aviso ([AvisoPlano]).
/// - Primeiro carregamento: progresso; erro com "Tentar novamente". Depois, a lista é mantida e o erro de uma
///   atualização vira SnackBar. Sucesso das alterações em SnackBar; erro no aviso de erro.
/// - Sem datas: `nenhumEvento`.
class ComunidadeEventoView extends StatefulWidget {
  const ComunidadeEventoView({super.key, required this.viewModel, required this.abrirLink});

  final ComunidadeEventoViewmodel viewModel;

  /// Abre o link do evento fora do app.
  final Future<void> Function(String url) abrirLink;

  /// Ícone da tela, do menu da comunidade e do card da Dashboard.
  static const icone = 'calendar-month-outline';
  static const iconeNovo = 'calendar-plus';

  /// Caminho da agenda da comunidade [comuId], com o [nome] para o título.
  static String caminho(int comuId, [String? nome]) => Uri(
    path: '${Routes.comunidadeEventos}/$comuId',
    queryParameters: nome == null || nome.isEmpty ? null : {'nome': nome},
  ).toString();

  @override
  State<ComunidadeEventoView> createState() => _ComunidadeEventoViewState();
}

class _ComunidadeEventoViewState extends State<ComunidadeEventoView> {
  ComunidadeEventoViewmodel get _vm => widget.viewModel;

  @override
  void dispose() {
    // A tela é dona do viewmodel (criado pela rota).
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.opcoesCommand]),
      builder: (context, _) {
        final carregar = _vm.carregarCommand;
        final titulo = _vm.titulo;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.translate('eventos')),
                if (titulo != null) Text(titulo, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            elevation: 0,
            actions: [
              IconButton(
                tooltip: strings.translate('atualizar'),
                onPressed: carregar.running ? null : carregar.execute,
                icon: ComunidadeView.icone(ComunidadeView.iconeAtualizar, Icons.refresh),
              ),
            ],
          ),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: ComunidadeEventoPainel(viewModel: _vm, abrirLink: widget.abrirLink),
          extendBody: true,
          bottomNavigationBar: ViewBottomActions(
            backLabel: strings.translate('voltar'),
            hideActionsTooltip: strings.translate('ocultarAcoes'),
            showActionsTooltip: strings.translate('exibirAcoes'),
            optionButton2: ComunidadeEventoPainel.botaoNovo(context, _vm),
          ),
        );
      },
    );
  }
}

/// Conteúdo da agenda de uma comunidade, usado pela tela própria ([ComunidadeEventoView]) e pela aba "Eventos" da
/// tela de comunidades: resumo, próximas e passadas, detalhe e as ações (com as confirmações, os avisos e o limite
/// do plano). Quem cria o [viewModel] o descarta.
class ComunidadeEventoPainel extends StatefulWidget {
  const ComunidadeEventoPainel({super.key, required this.viewModel, required this.abrirLink});

  final ComunidadeEventoViewmodel viewModel;
  final Future<void> Function(String url) abrirLink;

  /// Botão "Novo evento" da pílula inferior: só para quem gerencia.
  static ViewBottomAction botaoNovo(BuildContext context, ComunidadeEventoViewmodel? vm) => ViewBottomAction(
    text: AppLocalizations.of(context).translate('novoEvento'),
    icon: EventoCard.iconeData(ComunidadeEventoView.iconeNovo, Icons.add),
    isVisible: vm?.gerencia ?? false,
    isEnabled: vm != null && !vm.gravando && !vm.opcoesCommand.running,
    onPressed: vm == null ? null : () => formulario(context, vm),
  );

  /// Abre o formulário (inclusão ou alteração do [evento]), depois de carregar os endereços da
  /// comunidade; confirmado, grava pelo `salvarCommand` (o resultado aparece pelo painel).
  static Future<void> formulario(
    BuildContext context,
    ComunidadeEventoViewmodel vm, {
    ComunidadeEventoModel? evento,
  }) async {
    await vm.opcoesCommand.execute();
    final opcoes = vm.opcoesFormulario;
    if (!context.mounted || opcoes == null) return;
    final fuso = evento?.fuso ?? await vm.fusoLocal();
    if (!context.mounted) return;
    final gravacao = await EventoFormDialog.show(
      context,
      comuId: vm.comuId,
      fuso: fuso,
      opcoes: opcoes,
      evento: evento,
    );
    if (gravacao != null) vm.salvarCommand.execute(gravacao);
  }

  @override
  State<ComunidadeEventoPainel> createState() => _ComunidadeEventoPainelState();
}

class _ComunidadeEventoPainelState extends State<ComunidadeEventoPainel> {
  ComunidadeEventoViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _escutar(widget.viewModel);
  }

  @override
  void didUpdateWidget(covariant ComunidadeEventoPainel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      _parar(oldWidget.viewModel);
      _escutar(widget.viewModel);
    }
  }

  @override
  void dispose() {
    _parar(_vm);
    super.dispose();
  }

  void _escutar(ComunidadeEventoViewmodel vm) {
    vm.carregarCommand.addListener(_onCarregar);
    for (final c in vm.alteracoes) {
      c.addListener(_onAlteracao);
    }
    vm.responderCommand.addListener(_onResponder);
    vm.lembreteCommand.addListener(_onLembrete);
    for (final c in vm.alteracoesArquivos) {
      c.addListener(_onArquivo);
    }
  }

  void _parar(ComunidadeEventoViewmodel vm) {
    vm.carregarCommand.removeListener(_onCarregar);
    for (final c in vm.alteracoes) {
      c.removeListener(_onAlteracao);
    }
    vm.responderCommand.removeListener(_onResponder);
    vm.lembreteCommand.removeListener(_onLembrete);
    for (final c in vm.alteracoesArquivos) {
      c.removeListener(_onArquivo);
    }
  }

  void _onCarregar() {
    final command = _vm.carregarCommand;
    if (!mounted || !command.error || _vm.dados == null) return;
    final mensagem = ComunidadeView.mensagemErro(command.result);
    command.clearResult();
    _mostrarMensagem(mensagem);
  }

  void _onAlteracao() {
    if (!mounted) return;
    for (final command in _vm.alteracoes) {
      if (command.error) {
        final limite = AvisoPlano.doResultado(command.result);
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        if (limite != null) {
          AvisoPlano.mostrar(context, limite, comuId: _vm.comuId);
        } else {
          _mostrarErro(mensagem);
        }
      } else if (command.completed) {
        command.clearResult();
        _mostrarMensagem(command == _vm.excluirCommand ? 'registroExcluido' : 'registroSalvo');
      }
    }
  }

  void _onResponder() {
    final command = _vm.responderCommand;
    if (!mounted) return;
    if (command.error) {
      final mensagem = ComunidadeView.mensagemErro(command.result);
      command.clearResult();
      _mostrarErro(mensagem);
    } else if (command.result case Ok<bool>(value: final espera)) {
      command.clearResult();
      _mostrarMensagem(espera ? 'eventoNaListaEspera' : 'eventoRespostaSalva');
    }
  }

  void _onLembrete() {
    final command = _vm.lembreteCommand;
    if (!mounted) return;
    if (command.error) {
      final mensagem = ComunidadeView.mensagemErro(command.result);
      command.clearResult();
      _mostrarMensagem(mensagem);
    } else if (command.result case Ok<bool>(value: final ligado)) {
      command.clearResult();
      _mostrarMensagem(ligado ? 'eventoLembreteAgendado' : 'eventoLembreteCancelado');
    }
  }

  void _onArquivo() {
    if (!mounted) return;
    for (final command in _vm.alteracoesArquivos) {
      if (command.error) {
        final limite = AvisoPlano.doResultado(command.result);
        final mensagem = ComunidadeView.mensagemErro(command.result);
        command.clearResult();
        if (limite != null) {
          AvisoPlano.mostrar(context, limite, comuId: _vm.comuId);
        } else {
          _mostrarErro(mensagem);
        }
      } else if (command.completed) {
        // adicionar devolve nulo quando a pessoa desiste da escolha: sem mensagem
        final result = command.result;
        final enviado = command != _vm.adicionarArquivoCommand || (result is Ok && result.value != null);
        command.clearResult();
        if (enviado) {
          _mostrarMensagem(
            command == _vm.excluirArquivoCommand
                ? 'registroExcluido'
                : command == _vm.adicionarArquivoCommand
                ? 'eventoArquivoEnviado'
                : 'registroSalvo',
          );
        }
      }
    }
  }

  void _mostrarMensagem(String mensagem) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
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

  /// Confirmação com "Confirmar"/"Cancelar"; [aoConfirmar] depois de fechar.
  void _confirmar({
    required String titulo,
    required String texto,
    required VoidCallback aoConfirmar,
    bool perigo = true,
  }) {
    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate(titulo),
        description: texto,
        titleButtonPrimary: strings.translate('confirmar'),
        titleButtonSecondary: strings.translate('cancelar'),
        typeButtonsDialog: DialogBottomSheetTypeButtons.horizontalButtons,
        statusDialog: perigo ? DialogBottomSheetStatus.statusCritical : DialogBottomSheetStatus.statusDefault,
        onPressedPrimary: () {
          Navigator.of(context).pop();
          aoConfirmar();
        },
        onPressedSecondary: () => Navigator.of(context).pop(),
      ),
    ).showModal(context);
  }

  Future<void> _remarcar(EventoOcorrenciaModel data) async {
    final hoje = DateTime.now();
    final dia = await showDatePicker(
      context: context,
      initialDate: data.inicio.isBefore(hoje) ? hoje : data.inicio,
      firstDate: DateTime(hoje.year - 1),
      lastDate: DateTime(hoje.year + 5),
    );
    if (dia == null || !mounted) return;
    final hora = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(data.inicio));
    if (hora == null) return;
    final inicio = DateTime(dia.year, dia.month, dia.day, hora.hour, hora.minute);
    // Mantém a duração da data.
    final fim = data.fim == null ? null : inicio.add(data.fim!.difference(data.inicio));
    _vm.remarcarDataCommand.execute((data: data, inicio: inicio, fim: fim));
  }

  /// Texto do compartilhamento e do lembrete: título, comunidade, período, local e link.
  String _texto(EventoOcorrenciaModel data) => [
    data.evento.titulo,
    ?data.comuNome,
    ComunidadeEventoUseCase.periodo(data),
    ?data.localTexto,
    ?data.evento.link,
  ].join('\n');

  Future<void> _acao(EventoAcao acao, EventoOcorrenciaModel data) async {
    final strings = AppLocalizations.of(context);
    final ceveId = data.ceveId;
    switch (acao) {
      case EventoAcao.abrirLink:
        final link = data.evento.link;
        if (link != null) await widget.abrirLink(link);
      case EventoAcao.adicionarAgenda:
        final result = await _vm.adicionarAgenda(data);
        if (result is Error && mounted) _mostrarMensagem(kDefaultAppError);
      case EventoAcao.compartilhar:
        final result = await _vm.compartilhar(data, _texto(data));
        if (result is Error && mounted) _mostrarMensagem(kDefaultAppError);
      case EventoAcao.lembrete:
        final texto = '${strings.translate('eventoLembreteTexto')} ${ComunidadeEventoUseCase.periodo(data)}';
        _vm.lembreteCommand.execute((data: data, ligar: !_vm.temLembrete(data), texto: texto));
      case EventoAcao.presencas:
        await EventoPresencaSheet.show(context, viewModel: _vm, data: data);
        _vm.atualizar();
      case EventoAcao.editar:
        await ComunidadeEventoPainel.formulario(context, _vm, evento: data.evento);
      case EventoAcao.remarcarData:
        await _remarcar(data);
      case EventoAcao.cancelarData:
        _confirmar(
          titulo: 'eventoCancelarData',
          texto: '${data.evento.titulo}\n${ComunidadeEventoUseCase.periodo(data)}',
          aoConfirmar: () => _vm.cancelarDataCommand.execute(data),
        );
      case EventoAcao.restaurarData:
        _vm.restaurarDataCommand.execute(data);
      case EventoAcao.cancelarEvento:
        _confirmar(
          titulo: 'eventoCancelarEvento',
          texto: '${data.evento.titulo}\n\n${strings.translate('eventoCancelarEventoTexto')}',
          aoConfirmar: () => _vm.cancelarCommand.execute((ceveId: ceveId, cancelado: true, avisar: true)),
        );
      case EventoAcao.reativarEvento:
        _vm.cancelarCommand.execute((ceveId: ceveId, cancelado: false, avisar: false));
      case EventoAcao.excluir:
        _confirmar(
          titulo: 'confirmarExclusao',
          texto: '${data.evento.titulo}\n\n${strings.translate('eventoExcluirTexto')}',
          aoConfirmar: () {
            Navigator.of(context).pop();
            _vm.excluirCommand.execute(ceveId);
          },
        );
    }
  }

  void _arquivo(EventoArquivoAcao acao, EventoArquivoModel arquivo) {
    switch (acao) {
      case EventoArquivoAcao.abrir:
        final url = arquivo.url;
        if (url == null) return;
        // imagem em tela cheia no app (com cache), sem o nome original do arquivo; PDF fora dele
        arquivo.imagem ? FotoView.abrir(context, url, texto: arquivo.texto) : widget.abrirLink(url);
      case EventoArquivoAcao.excluir:
        _confirmar(
          titulo: 'confirmarExclusao',
          texto: arquivo.nome,
          aoConfirmar: () => _vm.excluirArquivoCommand.execute(arquivo),
        );
    }
  }

  void _abrir(EventoOcorrenciaModel data) =>
      EventoDetalheSheet.show(context, viewModel: _vm, data: data, onAcao: _acao, onArquivo: _arquivo);

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_vm, _vm.opcoesCommand]),
      builder: (context, _) {
        final carregar = _vm.carregarCommand;
        final ocupado = (carregar.running && _vm.dados != null) || _vm.gravando || _vm.opcoesCommand.running;
        return Column(
          children: [
            if (ocupado) const LinearProgressIndicator(),
            Expanded(child: _conteudo(context, strings)),
          ],
        );
      },
    );
  }

  Widget _conteudo(BuildContext context, AppLocalizations strings) {
    final command = _vm.carregarCommand;
    final dados = _vm.dados;
    if (dados == null && command.error) {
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
                icon: ComunidadeView.icone(ComunidadeView.iconeAtualizar, Icons.refresh),
                label: Text(strings.translate('tentarNovamente')),
              ),
            ],
          ),
        ),
      );
    }
    if (dados == null) return const Loading();

    final (:proximas, :passadas) = _vm.separadas;
    final resumo = _vm.resumo;
    return RefreshIndicator(
      onRefresh: command.execute,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(top: 8, bottom: ViewBottomActions.margemInferior(context, 8)),
        children: [
          if (resumo != null) _resumo(context, strings, resumo),
          _secao(context, strings.translate('eventosProximos')),
          if (proximas.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                children: [
                  ComunidadeView.icone(
                    ComunidadeEventoView.icone,
                    Icons.event_outlined,
                    size: 48,
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.translate(_vm.gerencia ? 'nenhumEventoGerencia' : 'nenhumEvento'),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          for (final (:data, :demais) in ComunidadeEventoUseCase.agrupar(proximas)) ...[
            EventoCard(key: ValueKey('evento${data.chave}'), data: data, onTap: () => _abrir(data)),
            if (demais.isNotEmpty)
              ExpansionTile(
                key: ValueKey('eventoDemais${data.ceveId}'),
                title: Text('${strings.translate('eventoOutrasDatas')} (${demais.length})'),
                subtitle: Text(data.evento.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
                children: [
                  for (final outra in demais)
                    EventoCard(key: ValueKey('evento${outra.chave}'), data: outra, onTap: () => _abrir(outra)),
                ],
              ),
          ],
          if (passadas.isNotEmpty)
            ExpansionTile(
              key: const Key('eventosPassados'),
              title: Text('${strings.translate('eventosPassados')} (${passadas.length})'),
              children: [
                for (final data in passadas)
                  EventoCard(key: ValueKey('evento${data.chave}'), data: data, onTap: () => _abrir(data)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _secao(BuildContext context, String titulo) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
    child: Text(titulo, style: Theme.of(context).textTheme.titleSmall),
  );

  Widget _resumo(BuildContext context, AppLocalizations strings, EventoResumoModel resumo) {
    final theme = Theme.of(context);
    Widget indicador(int valor, String rotulo) => Expanded(
      child: Column(
        children: [
          Text('$valor', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
          Text(strings.translate(rotulo), textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
        ],
      ),
    );
    return Card(
      key: const Key('eventoResumo'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            indicador(resumo.realizados, 'eventosRealizados'),
            indicador(resumo.proximos, 'eventosProximos90'),
            indicador(resumo.checkins, 'eventosCheckins'),
          ],
        ),
      ),
    );
  }
}
