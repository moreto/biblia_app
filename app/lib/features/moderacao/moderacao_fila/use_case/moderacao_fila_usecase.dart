import 'package:commons/commons.dart';
import 'package:intl/intl.dart';
import 'package:service/service.dart';

import '../../../../data/model/moderacao/moderacao_model.dart';
import '../repository/moderacao_fila_repository.dart';

/// Regras da tela "Moderação" (fila de conteúdos denunciados ou apontados pelo filtro de termos):
/// - [fila] traz os itens da situação escolhida;
/// - [decidir] mantém ou oculta um item pendente, com observação opcional (sem espaços nas pontas, até
///   [observacaoMax]; maior que isso, `observacaoMuitoLonga`);
/// - textos: [data] e [autor] (nome e apelido, `@apelido`, ou nulo se a conta foi excluída).
/// O acesso é da API: sem o perfil Administrador, ela responde 403 `acessoNegado`.
class ModeracaoFilaUseCase {
  ModeracaoFilaUseCase({required this.moderacaoFilaRepository});

  final ModeracaoFilaRepository moderacaoFilaRepository;

  /// Tamanho máximo da observação (o mesmo da API, `MODERACAO_OBSERVACAO_MAX`).
  static const observacaoMax = 256;

  Future<Result<List<ModeracaoItemModel>>> fila(ModeracaoStatus status) => moderacaoFilaRepository.fila(status);

  Future<Result<void>> decidir(ModeracaoItemModel item, {required bool ocultar, String? observacao}) {
    final texto = observacao?.trim() ?? '';
    if (texto.runes.length > observacaoMax) {
      return Future.value(Result.error(HandledException(message: 'observacaoMuitoLonga')));
    }
    return moderacaoFilaRepository.decidir(
      ModeracaoDecisaoBodyModel(modeId: item.modeId, ocultar: ocultar, observacao: texto.isEmpty ? null : texto),
    );
  }

  static String? data(DateTime? quando) => quando == null ? null : DateFormat('dd/MM/yyyy HH:mm').format(quando);

  /// "Nome (@apelido)", só um deles, ou nulo se não houver nenhum.
  static String? autor(ModeracaoItemModel item) {
    final nome = item.autorNome?.trim();
    final apelido = item.autorUsuario?.trim();
    final temNome = nome != null && nome.isNotEmpty;
    final temApelido = apelido != null && apelido.isNotEmpty;
    if (temNome && temApelido) return '$nome (@$apelido)';
    if (temNome) return nome;
    if (temApelido) return '@$apelido';
    return null;
  }

  static String mensagemErro(Exception error) => switch (error) {
    HandledException(message: final message) => message,
    HttpServiceException(message: final message?) => message,
    _ => kDefaultAppError,
  };
}
