import 'dart:typed_data';

import 'package:commons/commons.dart';

import '../../../../data/model/comunidade/comunidade_imagem_model.dart';

abstract class ComunidadeImagemRepository {
  /// Imagens da comunidade, a capa primeiro, e se o usuário pode alterá-las (`GET /v1/comunidade-imagem/:comuId`).
  Future<Result<ComunidadeImagensModel>> listar(int comuId);

  /// Envia uma imagem em três passos: reserva o envio (`POST /v1/comunidade-imagem/envio`), sobe [bytes] direto ao
  /// armazenamento pela URL recebida e confirma (`POST /v1/comunidade-imagem`), quando a API confere o tamanho e o
  /// tipo. A primeira vira a capa; [texto] é a legenda opcional.
  Future<Result<ComunidadeImagemModel>> enviar(
    int comuId, {
    required String tipo,
    required Uint8List bytes,
    String? texto,
  });

  /// Torna a imagem a capa da comunidade, ou deixa de ser (`PUT /v1/comunidade-imagem/capa`).
  Future<Result<void>> definirCapa(int cimaId, {required bool capa});

  /// Altera o texto da imagem; vazio remove (`PUT /v1/comunidade-imagem/texto`).
  Future<Result<void>> alterarTexto(int cimaId, String texto);

  /// Exclui a imagem, também do armazenamento (`DELETE /v1/comunidade-imagem/:cimaId`).
  Future<Result<void>> excluir(int cimaId);
}
