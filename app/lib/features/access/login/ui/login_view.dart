import 'package:app/l10n/app_localizations.dart';
import 'package:components/components.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/command.dart';
import '../../../../config/dialog_sheet.dart';
import '../../../bloqueio/ui/biometria_oferta.dart';
import '../../../../routing/routes.dart';
import '../../registro/ui/registro_view.dart';
import 'login_viewmodel.dart';

import 'package:app/config/theme_mode_button.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key, required this.viewModel});

  final LoginViewmodel viewModel;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  final _codigoController = TextEditingController();
  final _novaSenhaController = TextEditingController();
  final _confirmacaoController = TextEditingController();
  bool _senhaVisivel = false;

  LoginViewmodel get _vm => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _addListeners(_vm);
    _carregarEmailSalvo();
  }

  /// Preenche o e-mail lembrado, se o usuário ainda não digitou outro.
  Future<void> _carregarEmailSalvo() async {
    final email = await _vm.carregarEmailSalvo();
    if (!mounted || email == null || _emailController.text.isNotEmpty) return;
    _emailController.text = email;
  }

  @override
  void didUpdateWidget(covariant LoginView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel != widget.viewModel) {
      _removeListeners(oldWidget.viewModel);
      _addListeners(widget.viewModel);
    }
  }

  @override
  void dispose() {
    _removeListeners(_vm);
    _emailController.dispose();
    _senhaController.dispose();
    _codigoController.dispose();
    _novaSenhaController.dispose();
    _confirmacaoController.dispose();
    super.dispose();
  }

  void _addListeners(LoginViewmodel vm) {
    vm.loginCommand.addListener(_onLoginResult);
    vm.otpVerifyCommand.addListener(_onOtpVerifyResult);
    vm.otpSendCommand.addListener(_onOtpSendResult);
    vm.esqueciSenhaCommand.addListener(_onEsqueciSenhaResult);
    vm.esqueciSenhaConfirmarCommand.addListener(_onEsqueciSenhaConfirmarResult);
    vm.biometriaCommand.addListener(_onBiometriaResult);
  }

  void _removeListeners(LoginViewmodel vm) {
    vm.loginCommand.removeListener(_onLoginResult);
    vm.otpVerifyCommand.removeListener(_onOtpVerifyResult);
    vm.otpSendCommand.removeListener(_onOtpSendResult);
    vm.esqueciSenhaCommand.removeListener(_onEsqueciSenhaResult);
    vm.esqueciSenhaConfirmarCommand.removeListener(_onEsqueciSenhaConfirmarResult);
    vm.biometriaCommand.removeListener(_onBiometriaResult);
  }

  void _onLoginResult() => _handleLoginCommand(_vm.loginCommand, oferecerBiometria: true);

  void _onOtpVerifyResult() => _handleLoginCommand(_vm.otpVerifyCommand, oferecerBiometria: true);

  /// Entrou com a biometria: vai direto à dashboard. Cancelar o pedido da biometria não é erro.
  void _onBiometriaResult() {
    final command = _vm.biometriaCommand;
    if (command.error && _vm.errorMessage(command) == 'biometriaCancelada') {
      command.clearResult();
      return;
    }
    _handleLoginCommand(command);
  }

  /// Login com sucesso: depois da senha ou do código, oferece a biometria (se valer) antes de ir à dashboard. Se houver
  /// termo da LGPD sem aceite, a tela de aceite abre sobre a dashboard ("Voltar" leva à dashboard).
  Future<void> _handleLoginCommand(Command command, {bool oferecerBiometria = false}) async {
    if (command.error) {
      _showError(command);
    } else if (command.completed) {
      command.clearResult();
      if (oferecerBiometria) await _oferecerBiometria();
      if (!mounted) return;
      final pendente = await _vm.consentimentoPendente();
      if (!mounted) return;
      final router = GoRouter.of(context);
      router.go(Routes.dashboard);
      if (pendente) router.push(Routes.usuarioConsentimento);
    }
  }

  /// Pergunta se a pessoa quer entrar com a biometria nas próximas vezes. "Usar biometria" pede a biometria e ativa;
  /// "Agora não" não pergunta de novo; fechar sem responder pergunta no próximo login.
  Future<void> _oferecerBiometria() async {
    final email = _emailController.text;
    if (!await _vm.biometriaAOferecer(email) || !mounted) return;
    final strings = AppLocalizations.of(context);
    final aceitou = await DialogSheet.show<bool>(
      context,
      titulo: strings.translate('biometriaOfertaTitulo'),
      conteudo: const BiometriaOferta(),
    );
    if (aceitou == null || !mounted) return;
    if (!aceitou) {
      await _vm.recusarBiometria();
      return;
    }
    final result = await _vm.ativarBiometria(strings.translate('biometriaMotivo'), email: email);
    if (!mounted) return;
    final erro = _vm.mensagemDoErro(result);
    if (erro == 'biometriaCancelada') return;
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.translate(erro ?? 'biometriaAtivada'))));
  }

  void _onOtpSendResult() {
    final command = _vm.otpSendCommand;
    if (command.error) {
      _showError(command);
    } else if (command.completed) {
      command.clearResult();
      _codigoController.clear();
    }
  }

  void _onEsqueciSenhaResult() {
    final command = _vm.esqueciSenhaCommand;
    if (command.error) {
      _showError(command);
    } else if (command.completed) {
      command.clearResult();
      _codigoController.clear();
      _novaSenhaController.clear();
      _confirmacaoController.clear();
    }
  }

  /// Senha trocada: volta ao login por senha com o mesmo e-mail e avisa para entrar com a nova senha.
  void _onEsqueciSenhaConfirmarResult() {
    final command = _vm.esqueciSenhaConfirmarCommand;
    if (command.error) {
      _showError(command);
    } else if (command.completed) {
      command.clearResult();
      _setMode(LoginMode.senha);
      ScaffoldMessenger.maybeOf(context)
          ?.showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).translate('senhaAlteradaFacaLogin'))));
    }
  }

  void _showError(Command command) {
    final msgError = _vm.errorMessage(command);
    if (msgError == null) return;

    final strings = AppLocalizations.of(context);
    DialogBottomSheetWarning(
      dialogWarning: DialogWarning(
        title: strings.translate('error'),
        titleButtonPrimary: strings.translate('ok'),
        isDismissible: false,
        description: strings.translate(msgError),
        statusDialog: DialogBottomSheetStatus.statusCritical,
        onPressedPrimary: () => context.pop(),
      ),
    ).showModal(context);

    command.clearResult();
  }

  // ---------- ações ----------

  void _submitSenha() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _vm.loginCommand.execute((email: _emailController.text, senha: _senhaController.text));
  }

  void _enviarCodigo() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _vm.otpSendCommand.execute(_emailController.text);
  }

  void _submitCodigo() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _vm.otpVerifyCommand.execute((email: _emailController.text, otp: _codigoController.text));
  }

  void _enviarCodigoTrocaSenha() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _vm.esqueciSenhaCommand.execute(_emailController.text);
  }

  void _submitTrocaSenha() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _vm.esqueciSenhaConfirmarCommand.execute((
      email: _emailController.text,
      codigo: _codigoController.text,
      novaSenha: _novaSenhaController.text,
      confirmacao: _confirmacaoController.text,
    ));
  }

  void _setMode(LoginMode mode) {
    _senhaController.clear();
    _codigoController.clear();
    _novaSenhaController.clear();
    _confirmacaoController.clear();
    _senhaVisivel = false;
    _vm.setMode(mode);
  }

  // ---------- validações (regras no use case; aqui só traduz a chave) ----------

  String? _translate(String? key) => key == null ? null : AppLocalizations.of(context).translate(key);

  String? _validateEmail(String? value) => _translate(_vm.validateEmail(value));

  String? _validateSenha(String? value) => _translate(_vm.validateSenha(value));

  String? _validateCodigo(String? value) => _translate(_vm.validateCodigo(value));

  String? _validateNovaSenha(String? value) => _translate(_vm.validateNovaSenha(value));

  String? _validateConfirmacao(String? value) => _translate(_vm.validateConfirmacao(_novaSenhaController.text, value));

  // ---------- layout ----------

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: _vm, builder: (context, child) => _screen());
  }

  Widget _screen() {
    final strings = AppLocalizations.of(context);

    return Stack(
      children: [
        Scaffold(
          appBar: AppBar(title: Text(strings.translate('login')), elevation: 0, actions: const [ThemeModeButton()]),
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            strings.translate(switch (_vm.mode) {
                              LoginMode.senha => 'efetueLogin',
                              LoginMode.codigo => 'loginPorOTP',
                              LoginMode.esqueciSenha => 'trocarSenhaEsquecida',
                            }),
                            style: Theme.of(context).textTheme.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 32),
                          if (_vm.comBiometria && _vm.mode != LoginMode.esqueciSenha) ..._biometriaSection(strings),
                          _emailField(strings),
                          if (_vm.mode != LoginMode.esqueciSenha) _lembrarEmailCheck(strings),
                          const SizedBox(height: 16),
                          ...switch (_vm.mode) {
                            LoginMode.senha => _senhaSection(strings),
                            LoginMode.codigo => _codigoSection(strings),
                            LoginMode.esqueciSenha => _esqueciSenhaSection(strings),
                          },
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_vm.running) const Loading(),
      ],
    );
  }

  /// Biometria ativa neste aparelho: "Entrar com biometria" (a conta guardada, sem a senha) e, abaixo, o login de
  /// sempre.
  List<Widget> _biometriaSection(AppLocalizations strings) {
    final email = _vm.emailDaBiometria;
    final textTheme = Theme.of(context).textTheme;
    return [
      FilledButton.tonalIcon(
        onPressed: _vm.running ? null : () => _vm.biometriaCommand.execute(strings.translate('biometriaMotivo')),
        icon: const Icon(Icons.fingerprint_rounded),
        label: Text(strings.translate('entrarComBiometria')),
      ),
      if (email != null) ...[
        const SizedBox(height: 4),
        Text(email, style: textTheme.bodySmall, textAlign: TextAlign.center),
      ],
      const SizedBox(height: 16),
      Row(
        children: [
          const Expanded(child: Divider()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(strings.translate('ouEntreCom'), style: textTheme.bodySmall),
          ),
          const Expanded(child: Divider()),
        ],
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _emailField(AppLocalizations strings) {
    return TextFormField(
      controller: _emailController,
      enabled: !_vm.running,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      textInputAction: TextInputAction.next,
      onChanged: (_) => _vm.onEmailChanged(),
      decoration: InputDecoration(
        labelText: strings.translate('email'),
        hintText: strings.translate('informeEmail'),
        prefixIcon: const Icon(Icons.email_outlined),
      ),
      validator: _validateEmail,
    );
  }

  Widget _lembrarEmailCheck(AppLocalizations strings) {
    return CheckboxListTile(
      value: _vm.lembrarEmail,
      onChanged: _vm.running ? null : (value) => _vm.setLembrarEmail(value ?? false),
      title: Text(strings.translate('lembrarEmail')),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
    );
  }

  List<Widget> _senhaSection(AppLocalizations strings) {
    return [
      TextFormField(
        controller: _senhaController,
        enabled: !_vm.running,
        obscureText: !_senhaVisivel,
        autofillHints: const [AutofillHints.password],
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submitSenha(),
        decoration: InputDecoration(
          labelText: strings.translate('senha'),
          hintText: strings.translate('informeSenha'),
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: _senhaVisivelButton(strings),
        ),
        validator: _validateSenha,
      ),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: _vm.running ? null : () => _setMode(LoginMode.esqueciSenha),
            child: Text(strings.translate('esqueciSenha')),
          ),
          TextButton(
            onPressed: _vm.running ? null : () => _setMode(LoginMode.codigo),
            child: Text(strings.translate('esqueceuSenhaCodigo')),
          ),
        ],
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _vm.running ? null : _submitSenha, child: Text(strings.translate('login'))),
      const SizedBox(height: 24),
      ..._criarContaSection(strings),
    ];
  }

  /// "Não tem conta?" + botão "Criar conta": abre o cadastro; ao voltar com a conta ativada, preenche o e-mail
  /// cadastrado.
  List<Widget> _criarContaSection(AppLocalizations strings) {
    return [
      Text(
        strings.translate('naoTemConta'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _vm.running ? null : _abrirRegistro,
        icon: RegistroView.icone(RegistroView.iconeCabecalho, Icons.person_add_alt_outlined),
        label: Text(strings.translate('criarConta')),
      ),
    ];
  }

  Future<void> _abrirRegistro() async {
    final email = await context.push<String>(Routes.registro);
    if (!mounted || email == null || email.isEmpty) return;
    _emailController.text = email;
    _senhaController.clear();
  }

  List<Widget> _codigoSection(AppLocalizations strings) {
    if (!_vm.codigoEnviado) {
      return [
        Text(strings.translate('enviaremosCodigoAcesso'), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(onPressed: _vm.running ? null : _enviarCodigo, child: Text(strings.translate('enviarCodigo'))),
        const SizedBox(height: 8),
        _voltarSenhaButton(strings),
      ];
    }

    return [
      Text(strings.translate('codigoEnviadoSeguro'), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      TextFormField(
        controller: _codigoController,
        enabled: !_vm.running,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        maxLength: 6,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submitCodigo(),
        decoration: InputDecoration(
          labelText: strings.translate('codigoAcesso'),
          hintText: strings.translate('digiteCodigoEnviado'),
          prefixIcon: const Icon(Icons.pin_outlined),
          counterText: '',
        ),
        validator: _validateCodigo,
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: _vm.running ? null : _submitCodigo, child: Text(strings.translate('login'))),
      const SizedBox(height: 8),
      TextButton(onPressed: _vm.running ? null : _enviarCodigo, child: Text(strings.translate('reenviarCodigo'))),
      _voltarSenhaButton(strings),
    ];
  }

  /// "Esqueci a senha": 1) envia o código ao e-mail; 2) com o código, a nova senha e a confirmação, a API confere
  /// se o código é o enviado e troca a senha. Depois volta ao login por senha.
  List<Widget> _esqueciSenhaSection(AppLocalizations strings) {
    if (!_vm.codigoEnviado) {
      return [
        Text(strings.translate('enviaremosCodigoTrocaSenha'), textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _vm.running ? null : _enviarCodigoTrocaSenha,
          child: Text(strings.translate('enviarCodigo')),
        ),
        const SizedBox(height: 8),
        _voltarSenhaButton(strings),
      ];
    }

    return [
      Text(strings.translate('codigoTrocaSenhaEnviado'), textAlign: TextAlign.center),
      const SizedBox(height: 16),
      TextFormField(
        controller: _codigoController,
        enabled: !_vm.running,
        keyboardType: TextInputType.number,
        autofillHints: const [AutofillHints.oneTimeCode],
        maxLength: 6,
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: strings.translate('codigoTrocaSenha'),
          hintText: strings.translate('digiteCodigoEnviado'),
          prefixIcon: const Icon(Icons.pin_outlined),
          counterText: '',
        ),
        validator: _validateCodigo,
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _novaSenhaController,
        enabled: !_vm.running,
        obscureText: !_senhaVisivel,
        autofillHints: const [AutofillHints.newPassword],
        textInputAction: TextInputAction.next,
        decoration: InputDecoration(
          labelText: strings.translate('novaSenha'),
          hintText: strings.translate('informeNovaSenha'),
          helperText: strings.translate('senhaMinimo6'),
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: _senhaVisivelButton(strings),
        ),
        validator: _validateNovaSenha,
      ),
      const SizedBox(height: 16),
      TextFormField(
        controller: _confirmacaoController,
        enabled: !_vm.running,
        obscureText: !_senhaVisivel,
        autofillHints: const [AutofillHints.newPassword],
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _submitTrocaSenha(),
        decoration: InputDecoration(
          labelText: strings.translate('confirmeNovaSenha'),
          hintText: strings.translate('informeConfirmacaoSenha'),
          prefixIcon: const Icon(Icons.lock_outline),
        ),
        validator: _validateConfirmacao,
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: _vm.running ? null : _submitTrocaSenha, child: Text(strings.translate('alterarSenha'))),
      const SizedBox(height: 8),
      TextButton(
        onPressed: _vm.running ? null : _enviarCodigoTrocaSenha,
        child: Text(strings.translate('reenviarCodigo')),
      ),
      _voltarSenhaButton(strings),
    ];
  }

  Widget _senhaVisivelButton(AppLocalizations strings) {
    return IconButton(
      tooltip: strings.translate(_senhaVisivel ? 'ocultarSenha' : 'exibirSenha'),
      icon: Icon(_senhaVisivel ? Icons.visibility_off_outlined : Icons.visibility_outlined),
      onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
    );
  }

  Widget _voltarSenhaButton(AppLocalizations strings) {
    return TextButton(
      onPressed: _vm.running ? null : () => _setMode(LoginMode.senha),
      child: Text(strings.translate('voltarSenha')),
    );
  }
}
