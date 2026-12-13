import 'package:app/config/campo_lista.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:commons/commons.dart';
import 'package:components/components.dart' show ViewBottomActions;
import 'package:flutter/material.dart';
import 'package:service/service.dart';

import '../../../../config/idioma_preferencia.dart';
import '../../../../config/lembrete_leitura.dart';
import '../../../../config/tema_seletor.dart';
import '../../../bloqueio/ui/bloqueio_viewmodel.dart';
import '../preferencias_aparelho_viewmodel.dart';

import '../../use_case/usuario_usecase.dart';
import '../usuario_view.dart';
import '../usuario_viewmodel.dart';

/// Aba "Configurações" da tela "Meus dados".
///
/// No topo, com [preferencias], a seção "Neste aparelho": tema, idioma e lembrete diário de leitura (com o horário),
/// que valem na hora e ficam só no aparelho ([PreferenciasAparelhoViewmodel]); com [biometria], também entrar e
/// desbloquear o app com a biometria ([BiometriaViewmodel]).
///
/// Depois, as configurações da conta (`usuario_configuracao`): avisos por e-mail
/// ([UsuarioConfiguracaoOpcao.email]), leitura aberta e quantidade de registros guardados
/// ([UsuarioConfiguracaoQuantidade]). As escolhas ficam no viewmodel até o "Salvar" do botão inferior; "Descartar
/// alterações" volta para a configuração gravada. Sem configuração gravada, mostra os valores padrão com um aviso.
class UsuarioConfiguracaoTab extends StatelessWidget {
  const UsuarioConfiguracaoTab({super.key, required this.viewModel, this.preferencias, this.biometria});

  final UsuarioViewmodel viewModel;
  final PreferenciasAparelhoViewmodel? preferencias;
  final BiometriaViewmodel? biometria;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final gravada = viewModel.configuracao;
    if (viewModel.configuracaoEditada == null) return const SizedBox.shrink();
    final atualizadaEm = viewModel.data(gravada?.updateAt ?? gravada?.createdAt);

    return RefreshIndicator(
      onRefresh: viewModel.carregarCommand.execute,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // A pílula de ações flutua sobre o conteúdo: a lista termina abaixo dela.
        padding: EdgeInsets.only(bottom: ViewBottomActions.margemInferior(context, 16)),
        children: [
          if (preferencias case final preferencias?) _NesteAparelho(viewModel: preferencias, biometria: biometria),
          if (viewModel.configuracaoPadrao)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              color: scheme.secondaryContainer,
              child: ListTile(
                leading: UsuarioView.icone(
                  UsuarioView.iconeInformacao,
                  Icons.info_outline,
                  color: scheme.onSecondaryContainer,
                ),
                title: Text(
                  strings.translate('configuracaoPadraoAviso'),
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ),
            ),
          _secao(
            context,
            icone: UsuarioView.iconeAvisosEmail,
            fallback: Icons.mark_email_unread_outlined,
            titulo: strings.translate('avisosPorEmail'),
            children: [for (final opcao in UsuarioConfiguracaoOpcao.email) _opcao(context, strings, opcao)],
          ),
          _secao(
            context,
            icone: UsuarioConfiguracaoOpcao.emailLeitura.icone,
            fallback: Icons.menu_book_outlined,
            titulo: strings.translate('leituraBiblica'),
            children: [_opcao(context, strings, UsuarioConfiguracaoOpcao.leituraAberto)],
          ),
          _secao(
            context,
            icone: UsuarioView.iconeHistorico,
            fallback: Icons.history,
            titulo: strings.translate('historicoGuardado'),
            children: [for (final q in UsuarioConfiguracaoQuantidade.values) _quantidade(context, strings, q)],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    atualizadaEm == null ? '' : '${strings.translate('atualizadoEm')}: $atualizadaEm',
                    style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                if (viewModel.configuracaoAlterada && !viewModel.configuracaoPadrao)
                  TextButton.icon(
                    onPressed: viewModel.ocupado ? null : viewModel.descartarConfiguracao,
                    icon: UsuarioView.icone(UsuarioView.iconeDescartar, Icons.undo),
                    label: Text(strings.translate('descartarAlteracoes')),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _secao(
    BuildContext context, {
    required String icone,
    required IconData fallback,
    required String titulo,
    required List<Widget> children,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                UsuarioView.icone(icone, fallback, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _opcao(BuildContext context, AppLocalizations strings, UsuarioConfiguracaoOpcao opcao) => SwitchListTile(
    secondary: UsuarioView.icone(opcao.icone, Icons.tune),
    title: Text(strings.translate(opcao.titulo)),
    subtitle: Text(strings.translate(opcao.descricao)),
    value: viewModel.opcao(opcao),
    onChanged: viewModel.ocupado ? null : (valor) => viewModel.alterarOpcao(opcao, valor),
  );

  Widget _quantidade(BuildContext context, AppLocalizations strings, UsuarioConfiguracaoQuantidade quantidade) {
    final atual = viewModel.quantidade(quantidade) ?? 0;
    return ListTile(
      leading: UsuarioView.icone(quantidade.icone, Icons.tune),
      title: Text(strings.translate(quantidade.titulo)),
      subtitle: Text(strings.translate(quantidade.descricao)),
      trailing: TextButton.icon(
        iconAlignment: IconAlignment.end,
        icon: const Icon(Icons.arrow_drop_down),
        label: Text('$atual'),
        onPressed: viewModel.ocupado
            ? null
            : () async {
                final escolha = await escolherOpcao<int>(
                  context,
                  titulo: strings.translate(quantidade.titulo),
                  opcoes: [for (final valor in viewModel.opcoesQuantidade(quantidade)) OpcaoLista(valor, '$valor')],
                  selecionado: atual,
                );
                if (escolha != null && escolha.valor != atual) viewModel.alterarQuantidade(quantidade, escolha.valor);
              },
      ),
    );
  }
}

/// Seção "Neste aparelho": tema, idioma, lembrete diário de leitura e biometria.
class _NesteAparelho extends StatefulWidget {
  const _NesteAparelho({required this.viewModel, this.biometria});

  final PreferenciasAparelhoViewmodel viewModel;
  final BiometriaViewmodel? biometria;

  @override
  State<_NesteAparelho> createState() => _NesteAparelhoState();
}

class _NesteAparelhoState extends State<_NesteAparelho> {
  PreferenciasAparelhoViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.lembreteCommand.addListener(_onLembrete);
    widget.biometria?.alternarCommand.addListener(_onBiometria);
  }

  @override
  void dispose() {
    _vm.lembreteCommand.removeListener(_onLembrete);
    widget.biometria?.alternarCommand.removeListener(_onBiometria);
    super.dispose();
  }

  /// Biometria ligada ou desligada (ou erro; cancelar o pedido não é erro): avisa numa snackbar.
  void _onBiometria() {
    final biometria = widget.biometria;
    final command = biometria?.alternarCommand;
    if (!mounted || biometria == null || command == null || command.running || command.result == null) return;
    final mensagem = command.error ? biometria.erro : (biometria.ativo ? 'biometriaAtivada' : 'biometriaDesativada');
    command.clearResult();
    if (mensagem == null) return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  void _onLembrete() {
    final command = _vm.lembreteCommand;
    if (!mounted || !command.error) return;
    var mensagem = kDefaultAppError;
    if (command.result case Error(error: final exception)) {
      if (exception is HandledException) mensagem = exception.message;
      if (exception is HttpServiceException) mensagem = exception.message ?? kDefaultAppError;
    }
    command.clearResult();
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(mensagem))));
  }

  void _lembrete({required bool ligado, HorarioLembrete? horario}) {
    final strings = AppLocalizations.of(context);
    _vm.lembreteCommand.execute((
      ligado: ligado,
      horario: horario,
      titulo: strings.translate('lembreteLeituraTitulo'),
      texto: strings.translate('lembreteLeituraTexto'),
    ));
  }

  Future<void> _escolherHorario(HorarioLembrete atual) async {
    final escolhido = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: atual.hora, minute: atual.minuto),
    );
    if (escolhido == null || !mounted) return;
    _lembrete(ligado: true, horario: (hora: escolhido.hour, minuto: escolhido.minute));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _vm,
      builder: (context, _) {
        final lembrete = _vm.lembrete;
        final ocupado = _vm.lembreteCommand.running;
        return Card(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.phone_android, color: scheme.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      strings.translate('nesteAparelho'),
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(strings.translate('tema'), style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                TemaSeletor(selecionado: _vm.tema, onEscolher: _vm.setTema),
                const SizedBox(height: 16),
                CampoLista<Locale?>(
                  rotulo: strings.translate('idioma'),
                  valor: _vm.idioma,
                  opcoes: [
                    OpcaoLista<Locale?>(null, strings.translate('sistema')),
                    for (final idioma in kIdiomas) OpcaoLista<Locale?>(idioma.locale, idioma.nome),
                  ],
                  onChanged: _vm.setIdioma,
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: Text(strings.translate('lembreteLeitura')),
                  subtitle: Text(strings.translate('lembreteLeituraDescricao')),
                  value: lembrete != null,
                  onChanged: ocupado ? null : (ligado) => _lembrete(ligado: ligado),
                ),
                if (widget.biometria case final biometria?) _biometria(strings, biometria),
                if (lembrete != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.schedule),
                    title: Text(strings.translate('horario')),
                    trailing: TextButton(
                      onPressed: ocupado ? null : () => _escolherHorario(lembrete),
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatTimeOfDay(TimeOfDay(hour: lembrete.hora, minute: lembrete.minuto)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// "Entrar com biometria": sem biometria nem senha de tela no aparelho, a opção fica desabilitada.
  Widget _biometria(AppLocalizations strings, BiometriaViewmodel biometria) => ListenableBuilder(
    listenable: Listenable.merge([biometria, biometria.alternarCommand]),
    builder: (context, _) {
      final habilitada = biometria.disponivel && !biometria.alternarCommand.running;
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.fingerprint_rounded),
        title: Text(strings.translate('biometriaTitulo')),
        subtitle: Text(
          strings.translate(
            !biometria.carregada || biometria.disponivel ? 'biometriaDescricao' : 'biometriaIndisponivel',
          ),
        ),
        value: biometria.ativo,
        onChanged: habilitada
            ? (ativar) => biometria.alternarCommand.execute((ativar, strings.translate('biometriaMotivo')))
            : null,
      );
    },
  );
}
