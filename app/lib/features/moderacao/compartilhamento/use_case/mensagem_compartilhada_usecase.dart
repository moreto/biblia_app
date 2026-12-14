import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../repository/moderacao_texto_repository.dart';

/// Regras da mensagem que o usuário escreve (ou dita) antes do trecho compartilhado (folha "Compartilhar").
///
/// - mensagem vazia não vai à API;
/// - a API confere o texto (`/v1/moderacao/texto`): recusa ([recusas], 400) vira o erro mostrado na folha; aceito,
///   compartilha o texto limpo devolvido;
/// - qualquer outra falha (sem rede, 5xx, 429, rota inexistente, header) deixa o compartilhamento seguir com o texto
///   digitado: o texto não fica guardado no app e compartilhar não deve depender da conexão.
class MensagemCompartilhadaUseCase {
  MensagemCompartilhadaUseCase({required this.moderacaoTextoRepository});

  final ModeracaoTextoRepository moderacaoTextoRepository;

  /// Tamanho máximo da mensagem (o mesmo da API).
  static const mensagemMaxima = 500;

  /// Respostas 400 da API que recusam o texto.
  static const recusas = {'textoNaoPermitido', 'dadosInvalidos'};

  /// Texto a compartilhar ou o erro (chave de tradução) que impede o compartilhamento.
  Future<Result<String>> verificar(String mensagem) async {
    final texto = mensagem.trim();
    if (texto.isEmpty) return const Result.ok('');
    if (texto.runes.length > mensagemMaxima) {
      return Result.error(HandledException(message: 'mensagemCompartilharMuitoLonga'));
    }

    final result = await moderacaoTextoRepository.verificar(texto);
    return switch (result) {
      Ok(value: final limpo) => Result.ok(limpo),
      Error(error: HttpServiceException(code: 400, :final String message)) when recusas.contains(message) =>
        Result.error(HandledException(message: message)),
      Error() => Result.ok(texto),
    };
  }
}
