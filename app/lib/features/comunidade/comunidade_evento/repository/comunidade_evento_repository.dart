import 'dart:typed_data';

import 'package:commons/commons.dart';

import '../../../../data/model/comunidade/comunidade_evento_model.dart';

/// Agenda da comunidade (`/v1/comunidade-evento`). Uma data do evento é identificada pelo início original
/// (`ocorrencia`), como a listagem devolve.
abstract class ComunidadeEventoRepository {
  /// Datas da comunidade entre [de] e [ate] (padrão da API: 30 dias atrás a 90 à frente), com `gerencia` e
  /// `participa` (`GET /v1/comunidade-evento/:comuId`). Quem não participa só vê os públicos.
  Future<Result<EventosComunidadeModel>> listar(int comuId, {DateTime? de, DateTime? ate});

  /// Próximas datas das comunidades do usuário e dos eventos públicos que respondeu
  /// (`GET /v1/comunidade-evento/proximos`).
  Future<Result<List<EventoOcorrenciaModel>>> proximos({int? dias});

  /// Datas realizadas, próximas e check-ins (`GET /v1/comunidade-evento/:comuId/resumo`); só membros.
  Future<Result<EventoResumoModel>> resumo(int comuId);

  /// Inclui (sem `ceveId`) ou altera o evento (`POST`/`PUT /v1/comunidade-evento`). 403 `planoLimite` no limite de
  /// eventos ativos do plano da comunidade.
  Future<Result<ComunidadeEventoModel>> salvar(ComunidadeEventoModel evento, {bool avisar = false});

  /// Exclui o evento, com as datas e presenças (`DELETE /v1/comunidade-evento/:ceveId`).
  Future<Result<void>> excluir(int ceveId);

  /// Cancela ou reativa o evento inteiro (`PUT /v1/comunidade-evento/cancelar`).
  Future<Result<void>> cancelar(int ceveId, {required bool cancelado, bool avisar = false});

  /// Cancela ([cancelada]), remarca ([inicio] e [fim]) ou restaura ([restaurar]) uma data
  /// (`PUT /v1/comunidade-evento/data`).
  Future<Result<void>> alterarData(
    int ceveId,
    DateTime ocorrencia, {
    bool cancelada = false,
    DateTime? inicio,
    DateTime? fim,
    bool restaurar = false,
  });

  /// Responde à data ([EventoResposta]); devolve se o "vou" ficou na lista de espera
  /// (`PUT /v1/comunidade-evento/presenca`).
  Future<Result<bool>> responder(int ceveId, DateTime ocorrencia, String resposta);

  /// Pessoas da data, com a resposta e o check-in (`GET /v1/comunidade-evento/presenca/:ceveId?ocorrencia=`).
  Future<Result<List<EventoPresencaModel>>> presencas(int ceveId, DateTime ocorrencia);

  /// Marca ou desmarca a presença de [usuaId] na data (`PUT /v1/comunidade-evento/checkin`).
  Future<Result<void>> checkin(int ceveId, DateTime ocorrencia, int usuaId, {required bool presente});

  /// Arquivos do evento, a capa primeiro (`GET /v1/comunidade-evento-arquivo/:ceveId`).
  Future<Result<List<EventoArquivoModel>>> arquivos(int ceveId);

  /// Envia um arquivo ao evento em três passos: reserva o envio (`POST /v1/comunidade-evento-arquivo/envio`), sobe
  /// [bytes] direto ao armazenamento pela URL recebida e confirma (`POST /v1/comunidade-evento-arquivo`), quando a
  /// API confere o tamanho e o tipo. Com [capa] (imagens), vira a capa se o evento não tiver uma;
  /// [texto] é a legenda opcional da imagem.
  Future<Result<EventoArquivoModel>> enviarArquivo(
    int ceveId, {
    required String nome,
    required String tipo,
    required Uint8List bytes,
    bool capa = false,
    String? texto,
  });

  /// Torna a imagem a capa do evento, ou deixa de ser (`PUT /v1/comunidade-evento-arquivo/capa`).
  Future<Result<void>> definirCapa(int cearId, {required bool capa});

  /// Altera o texto da imagem; vazio remove (`PUT /v1/comunidade-evento-arquivo/texto`).
  Future<Result<void>> alterarTexto(int cearId, String texto);

  /// Exclui o arquivo (`DELETE /v1/comunidade-evento-arquivo/:cearId`).
  Future<Result<void>> excluirArquivo(int cearId);
}
