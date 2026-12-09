import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../../config/compartilhamento.dart';
import '../../../../../data/model/oracao/oracao_model.dart';
import '../repository/oracao_repository.dart';

/// Regras do card "Oração" da dashboard e da home: sorteio ([aleatoria]) e compartilhamento ([compartilhar], com a
/// mensagem opcional antes da oração, como no versículo; só com [compartilhamento]).
class OracaoUseCase {
  OracaoUseCase({required this.oracaoRepository, this.compartilhamento});

  final OracaoRepository oracaoRepository;
  final Compartilhamento? compartilhamento;

  bool get compartilhamentoDisponivel => compartilhamento != null;

  /// Texto compartilhado: a [mensagem] (se houver), o nome e o texto da oração.
  static String textoCompartilhado(OracaoModel oracao, {String? mensagem}) {
    final corpo = '${oracao.oracNome.trim()}\n\n${oracao.oracTexto.trim()}';
    final limpa = mensagem?.trim() ?? '';
    return limpa.isEmpty ? corpo : '$limpa\n\n$corpo';
  }

  /// Abre o compartilhamento do sistema com a oração (o nome vai como assunto); falha só vai para o log.
  Future<void> compartilhar(OracaoModel oracao, {String? mensagem}) async {
    try {
      await compartilhamento?.compartilhar(textoCompartilhado(oracao, mensagem: mensagem), assunto: oracao.oracNome);
    } catch (e) {
      Log.print('compartilhamento falhou: $e');
    }
  }

  /// Sorteia uma oração. A API responde 404 `registroNaoEncontrado` quando não há orações cadastradas;
  /// esse caso vira `nenhumaOracaoCadastrada`, para o card não mostrar uma mensagem genérica.
  Future<Result<OracaoModel>> aleatoria() async {
    final result = await oracaoRepository.aleatoria();
    switch (result) {
      case Ok<OracaoModel>():
        return Result.ok(result.value);
      case Error<OracaoModel>(error: final error):
        if (_semOracoes(error)) {
          return Result.error(HandledException(message: 'nenhumaOracaoCadastrada'));
        }
        return Result.error(error);
    }
  }

  static bool _semOracoes(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
