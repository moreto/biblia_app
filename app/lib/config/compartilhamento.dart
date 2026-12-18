import 'package:share_plus/share_plus.dart';

/// Nome do app nos compartilhamentos.
const kAppNome = 'Bíblia Revelata';

/// Página do app, com o botão de instalar. É a página da API (e não a da loja) porque abre em qualquer aparelho e o
/// destino do botão pode mudar sem publicar o app de novo.
const kAppLinkInstalacao = 'https://revelata-api.vercel.app/app';

/// Nome do app e link de instalação, no fim de tudo o que o app compartilha.
const kAppAssinatura = '$kAppNome\n$kAppLinkInstalacao';

/// Compartilhamento de texto pelo sistema (WhatsApp, e-mail etc.).
///
/// Abstração sobre o plugin `share_plus` para poder ser substituída nos testes.
abstract interface class Compartilhamento {
  /// Abre o compartilhamento do sistema com [texto]; [assunto] vai como assunto (ex.: no e-mail).
  Future<void> compartilhar(String texto, {String? assunto});
}

/// [Compartilhamento] com a folha de compartilhamento nativa do aparelho. Todo texto sai com [kAppAssinatura] no fim.
class CompartilhamentoSistema implements Compartilhamento {
  const CompartilhamentoSistema();

  /// O [texto], uma linha em branco e o nome do app com o link de instalação.
  static String comAssinatura(String texto) => '${texto.trimRight()}\n\n$kAppAssinatura';

  @override
  Future<void> compartilhar(String texto, {String? assunto}) async {
    await SharePlus.instance.share(ShareParams(text: comAssinatura(texto), subject: assunto));
  }
}
