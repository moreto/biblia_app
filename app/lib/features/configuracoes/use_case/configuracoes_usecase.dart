import 'package:commons/commons.dart';

import '../../usuario/use_case/usuario_usecase.dart';

/// A versão instalada do app: o nome (`1.0.5`), o build (`1`) e quando foi instalado (`null` se o sistema não
/// informa).
typedef VersaoInstalada = ({String versao, String build, DateTime? instaladoEm});

/// Regras da tela Configurações (`Routes.configuracoes`).
///
/// - troca de senha: as regras e a criptografia são as do [UsuarioUseCase] (senha atual, nova com ao menos
///   [UsuarioUseCase.senhaMinimo] caracteres e diferente da atual, confirmação igual; `PUT /v1/acesso/senha`);
/// - [versaoInstalada]: a versão do app, mostrada no rodapé (`null` se não der para ler).
///
/// Tema, idioma e lembrete ficam no `PreferenciasAparelhoUseCase`; a biometria, no `BloqueioUseCase`.
class ConfiguracoesUseCase {
  ConfiguracoesUseCase({required this.usuarioUseCase, this.lerVersao});

  final UsuarioUseCase usuarioUseCase;

  /// Lê a versão instalada (injetável nos testes); nula, a tela não mostra a versão.
  final Future<VersaoInstalada?> Function()? lerVersao;

  /// Mensagem (chave de tradução) da senha trocada.
  static const kSenhaAlterada = UsuarioUseCase.kSenhaAlterada;

  String? validateSenhaAtual(String? senha) => usuarioUseCase.validateSenhaAtual(senha);

  String? validateNovaSenha(String? atual, String? nova) => usuarioUseCase.validateNovaSenha(atual, nova);

  String? validateConfirmacao(String? nova, String? confirmacao) =>
      usuarioUseCase.validateConfirmacao(nova, confirmacao);

  /// Valida, criptografa e troca a senha.
  Future<Result<void>> alterarSenha({
    required String senhaAtual,
    required String novaSenha,
    required String confirmacao,
  }) => usuarioUseCase.alterarSenha(senhaAtual: senhaAtual, novaSenha: novaSenha, confirmacao: confirmacao);

  Future<VersaoInstalada?> versaoInstalada() async {
    final ler = lerVersao;
    if (ler == null) return null;
    try {
      return await ler();
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Versão');
      return null;
    }
  }
}
