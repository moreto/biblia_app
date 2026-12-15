import 'package:material_ui/material_ui.dart';

import '../../../../config/dialog_sheet.dart';
import '../../../../l10n/app_localizations.dart';
import '../configuracoes_viewmodel.dart';

/// Formulário "Alterar senha" (aberto num `DialogSheet` pela tela Configurações): senha atual, nova senha e
/// confirmação, com exibir/ocultar. Com a senha trocada, fecha devolvendo `true`; erros da API aparecem no próprio
/// formulário.
class TrocarSenhaForm extends StatefulWidget {
  const TrocarSenhaForm({super.key, required this.viewModel});

  final ConfiguracoesViewmodel viewModel;

  /// Abre o formulário; completa com `true` se a senha foi trocada.
  static Future<bool> show(BuildContext context, ConfiguracoesViewmodel viewModel) async =>
      await DialogSheet.show<bool>(
        context,
        titulo: AppLocalizations.of(context).translate('alterarSenha'),
        conteudo: TrocarSenhaForm(viewModel: viewModel),
        isDismissible: false,
      ) ??
      false;

  @override
  State<TrocarSenhaForm> createState() => _TrocarSenhaFormState();
}

class _TrocarSenhaFormState extends State<TrocarSenhaForm> {
  final _form = GlobalKey<FormState>();
  final _atual = TextEditingController();
  final _nova = TextEditingController();
  final _confirmacao = TextEditingController();
  bool _visivel = false;

  ConfiguracoesViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _vm.alterarSenhaCommand.addListener(_onResultado);
  }

  @override
  void dispose() {
    _vm.alterarSenhaCommand.removeListener(_onResultado);
    _atual.dispose();
    _nova.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  /// Trocada: fecha. Erro: continua aberto mostrando a mensagem (até a próxima tentativa).
  void _onResultado() {
    final command = _vm.alterarSenhaCommand;
    if (!mounted || !command.completed) return;
    command.clearResult();
    Navigator.of(context).pop(true);
  }

  void _alterar() {
    FocusScope.of(context).unfocus();
    if (!(_form.currentState?.validate() ?? false)) return;
    _vm.alterarSenhaCommand.execute((senhaAtual: _atual.text, novaSenha: _nova.text, confirmacao: _confirmacao.text));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final theme = Theme.of(context);
    String? traduzir(String? chave) => chave == null ? null : strings.translate(chave);

    return ListenableBuilder(
      listenable: _vm.alterarSenhaCommand,
      builder: (context, _) {
        final command = _vm.alterarSenhaCommand;
        final habilitado = !command.running;
        final erro = command.error ? ConfiguracoesViewmodel.mensagemErro(command.result) : null;
        return AutofillGroup(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(strings.translate('alterarSenhaIntro'), style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _atual,
                  enabled: habilitado,
                  obscureText: !_visivel,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: strings.translate('senhaAtual'),
                    hintText: strings.translate('informeSenhaAtual'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: strings.translate(_visivel ? 'ocultarSenha' : 'exibirSenha'),
                      onPressed: () => setState(() => _visivel = !_visivel),
                      icon: Icon(_visivel ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    ),
                  ),
                  validator: (valor) => traduzir(_vm.validateSenhaAtual(valor)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nova,
                  enabled: habilitado,
                  obscureText: !_visivel,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: strings.translate('novaSenha'),
                    hintText: strings.translate('informeNovaSenha'),
                    helperText: strings.translate('senhaMinimo6'),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (valor) => traduzir(_vm.validateNovaSenha(_atual.text, valor)),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirmacao,
                  enabled: habilitado,
                  obscureText: !_visivel,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _alterar(),
                  decoration: InputDecoration(
                    labelText: strings.translate('confirmeNovaSenha'),
                    hintText: strings.translate('informeConfirmacaoSenha'),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  validator: (valor) => traduzir(_vm.validateConfirmacao(_nova.text, valor)),
                ),
                if (erro != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    strings.translate(erro),
                    key: const ValueKey('trocarSenhaErro'),
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
                DialogSheet.acoes([
                  OutlinedButton(
                    onPressed: habilitado ? () => Navigator.of(context).pop(false) : null,
                    child: Text(strings.translate('cancelar')),
                  ),
                  FilledButton(
                    onPressed: habilitado ? _alterar : null,
                    child: command.running
                        ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(strings.translate('alterarSenha')),
                  ),
                ]),
              ],
            ),
          ),
        );
      },
    );
  }
}
