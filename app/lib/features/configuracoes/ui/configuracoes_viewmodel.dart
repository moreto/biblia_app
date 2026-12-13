import 'package:commons/commons.dart';
import 'package:flutter/foundation.dart';
import 'package:service/service.dart';

import '../../../config/command.dart';
import '../use_case/configuracoes_usecase.dart';

/// Senha atual, nova senha e confirmação, como digitadas no formulário.
typedef TrocaSenhaForm = ({String senhaAtual, String novaSenha, String confirmacao});

/// Estado da tela Configurações: a troca de senha ([alterarSenhaCommand]) e a versão instalada (lida ao criar). As
/// regras ficam no [ConfiguracoesUseCase].
class ConfiguracoesViewmodel extends ChangeNotifier {
  ConfiguracoesViewmodel({required this.configuracoesUseCase}) {
    _carregarVersao();
  }

  final ConfiguracoesUseCase configuracoesUseCase;

  late final Command1<void, TrocaSenhaForm> alterarSenhaCommand = Command1(_alterarSenha);

  VersaoInstalada? _versaoInstalada;
  bool _descartado = false;

  /// A versão instalada, mostrada no rodapé (`null` até ler, ou se não der para ler).
  VersaoInstalada? get versaoInstalada => _versaoInstalada;

  String? validateSenhaAtual(String? senha) => configuracoesUseCase.validateSenhaAtual(senha);

  String? validateNovaSenha(String? atual, String? nova) => configuracoesUseCase.validateNovaSenha(atual, nova);

  String? validateConfirmacao(String? nova, String? confirmacao) =>
      configuracoesUseCase.validateConfirmacao(nova, confirmacao);

  /// Chave de tradução do erro de um resultado, ou null se não houve erro.
  static String? mensagemErro(Result? result) => switch (result) {
    Error(error: HandledException(message: final message)) => message,
    Error(error: HttpServiceException(message: final message?)) => message,
    Error() => kDefaultAppError,
    _ => null,
  };

  Future<Result<void>> _alterarSenha(TrocaSenhaForm form) async {
    final result = await configuracoesUseCase.alterarSenha(
      senhaAtual: form.senhaAtual,
      novaSenha: form.novaSenha,
      confirmacao: form.confirmacao,
    );
    if (result case Error(error: final error)) Log.print(error.toString(), name: kApp, title: 'Erro');
    return result;
  }

  Future<void> _carregarVersao() async {
    _versaoInstalada = await configuracoesUseCase.versaoInstalada();
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    alterarSenhaCommand.dispose();
    super.dispose();
  }
}
