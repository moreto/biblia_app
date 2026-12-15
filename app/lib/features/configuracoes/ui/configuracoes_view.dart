import 'package:app/config/theme_mode_button.dart';
import 'package:app/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../../bloqueio/ui/bloqueio_viewmodel.dart';
import '../../usuario/ui/preferencias_aparelho_viewmodel.dart';
import '../use_case/configuracoes_usecase.dart';
import 'configuracoes_viewmodel.dart';
import 'widgets/neste_aparelho_secao.dart';
import 'widgets/trocar_senha_form.dart';

/// Tela Configurações (`Routes.configuracoes`, item do menu App):
///
/// - Conta: "Alterar senha" abre o [TrocarSenhaForm];
/// - Segurança: entrar e desbloquear o app com a biometria ([BiometriaViewmodel]); sem biometria nem senha de tela
///   no aparelho, a opção fica desabilitada;
/// - Neste aparelho ([NesteAparelhoSecao]): tema, idioma e lembrete diário de leitura;
/// - Apresentação: rever a apresentação do app ([onApresentacao]);
/// - rodapé: a versão instalada.
class ConfiguracoesView extends StatefulWidget {
  const ConfiguracoesView({
    super.key,
    required this.viewModel,
    required this.preferencias,
    required this.biometria,
    required this.onApresentacao,
  });

  final ConfiguracoesViewmodel viewModel;
  final PreferenciasAparelhoViewmodel preferencias;
  final BiometriaViewmodel biometria;

  /// Abre a apresentação do app de novo.
  final VoidCallback onApresentacao;

  @override
  State<ConfiguracoesView> createState() => _ConfiguracoesViewState();
}

class _ConfiguracoesViewState extends State<ConfiguracoesView> {
  ConfiguracoesViewmodel get _vm => widget.viewModel;
  BiometriaViewmodel get _biometria => widget.biometria;

  @override
  void initState() {
    super.initState();
    _biometria.alternarCommand.addListener(_onBiometria);
  }

  @override
  void dispose() {
    _biometria.alternarCommand.removeListener(_onBiometria);
    _biometria.dispose();
    widget.preferencias.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _mensagem(String chave) {
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate(chave))));
  }

  /// Biometria ligada ou desligada (ou erro; cancelar o pedido não é erro): avisa numa snackbar.
  void _onBiometria() {
    final command = _biometria.alternarCommand;
    if (!mounted || command.running || command.result == null) return;
    final mensagem = command.error ? _biometria.erro : (_biometria.ativo ? 'biometriaAtivada' : 'biometriaDesativada');
    command.clearResult();
    if (mensagem != null) _mensagem(mensagem);
  }

  Future<void> _alterarSenha() async {
    if (await TrocarSenhaForm.show(context, _vm) && mounted) _mensagem(ConfiguracoesUseCase.kSenhaAlterada);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.translate('configuracoes')), actions: const [ThemeModeButton()]),
      // a versão instalada, fixa na base da tela
      bottomNavigationBar: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => _VersaoRodape(_vm.versaoInstalada),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          _Secao(
            icone: Icons.person_outline,
            titulo: strings.translate('conta'),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.lock_reset),
                title: Text(strings.translate('alterarSenha')),
                subtitle: Text(strings.translate('alterarSenhaDescricao')),
                trailing: const Icon(Icons.chevron_right),
                onTap: _alterarSenha,
              ),
            ],
          ),
          _Secao(
            icone: Icons.shield_outlined,
            titulo: strings.translate('seguranca'),
            children: [_biometriaOpcao(strings)],
          ),
          NesteAparelhoSecao(viewModel: widget.preferencias),
          _Secao(
            icone: Icons.slideshow_outlined,
            titulo: strings.translate('apresentacao'),
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.auto_stories_outlined),
                title: Text(strings.translate('verApresentacao')),
                subtitle: Text(strings.translate('verApresentacaoDescricao')),
                trailing: const Icon(Icons.chevron_right),
                onTap: widget.onApresentacao,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _biometriaOpcao(AppLocalizations strings) => ListenableBuilder(
    listenable: Listenable.merge([_biometria, _biometria.alternarCommand]),
    builder: (context, _) {
      final habilitada = _biometria.disponivel && !_biometria.alternarCommand.running;
      return SwitchListTile(
        contentPadding: EdgeInsets.zero,
        secondary: const Icon(Icons.fingerprint_rounded),
        title: Text(strings.translate('biometriaTitulo')),
        subtitle: Text(
          strings.translate(
            !_biometria.carregada || _biometria.disponivel ? 'biometriaDescricao' : 'biometriaIndisponivel',
          ),
        ),
        value: _biometria.ativo,
        onChanged: habilitada
            ? (ativar) => _biometria.alternarCommand.execute((ativar, strings.translate('biometriaMotivo')))
            : null,
      );
    },
  );
}

/// Um card com o título da seção (ícone e texto na cor primária) e as opções.
class _Secao extends StatelessWidget {
  const _Secao({required this.icone, required this.titulo, required this.children});

  final IconData icone;
  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Text(
                  titulo,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(color: scheme.primary, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// "versão 1.0.5 (1) · 13/12/2026", em letra pequena, colado na base da tela.
class _VersaoRodape extends StatelessWidget {
  const _VersaoRodape(this.versao);

  final VersaoInstalada? versao;

  @override
  Widget build(BuildContext context) {
    final versao = this.versao;
    if (versao == null) return const SizedBox.shrink();
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final instaladoEm = versao.instaladoEm;
    final data = instaladoEm == null ? null : MaterialLocalizations.of(context).formatShortDate(instaladoEm.toLocal());
    final texto =
        '${strings.translate('versaoApp')} ${versao.versao} (${versao.build})${data == null ? '' : ' · $data'}';
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Text(
          texto,
          key: const ValueKey('versaoInstalada'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    );
  }
}
