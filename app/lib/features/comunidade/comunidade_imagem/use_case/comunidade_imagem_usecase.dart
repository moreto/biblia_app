import 'dart:typed_data';

import 'package:commons/commons.dart';

import '../../../../config/seletor_arquivo.dart';
import '../../../../data/model/comunidade/comunidade_evento_model.dart' show kEventoArquivoMaxBytes;
import '../../../../data/model/comunidade/comunidade_imagem_model.dart';
import '../../comunidade_evento/use_case/comunidade_evento_usecase.dart';
import '../repository/comunidade_imagem_repository.dart';

/// Regras das imagens da comunidade: escolher na galeria ou tirar com a câmera, conferir (JPG, PNG ou WEBP, até 10 MB,
/// pelo conteúdo, como a API) e enviar; definir a capa, alterar o texto e excluir.
class ComunidadeImagemUseCase {
  const ComunidadeImagemUseCase({required this.comunidadeImagemRepository, this.seletorArquivo});

  final ComunidadeImagemRepository comunidadeImagemRepository;

  /// Escolha da imagem no aparelho; nulo, não há como adicionar.
  final SeletorArquivo? seletorArquivo;

  Future<Result<ComunidadeImagensModel>> listar(int comuId) => comunidadeImagemRepository.listar(comuId);

  /// A comunidade chegou ao limite de imagens do plano dela ([ComunidadeImagensModel.limite]; nulo = sem limite).
  static bool noLimite(ComunidadeImagensModel dados) =>
      ComunidadeEventoUseCase.arquivosNoLimite(dados.imagens.length, dados.limite);

  /// Escolhe uma imagem (com [camera], tira a foto) e envia; `Result.ok(null)` se a pessoa desistiu. [pedirTexto]
  /// recebe a imagem e devolve o texto opcional dela, ou nulo se a pessoa desistiu do envio.
  Future<Result<ComunidadeImagemModel?>> adicionar(
    int comuId, {
    bool camera = false,
    Future<String?> Function(Uint8List bytes)? pedirTexto,
  }) async {
    final Uint8List bytes;
    try {
      final escolhida = camera ? await seletorArquivo?.tirarFoto() : await seletorArquivo?.escolher(imagem: true);
      if (escolhida == null) return const Result.ok(null);
      if ((escolhida.tamanho ?? 0) > kEventoArquivoMaxBytes) {
        return Result.error(HandledException(message: 'arquivoMuitoGrande'));
      }
      bytes = await escolhida.ler();
    } on HandledException catch (error) {
      return Result.error(error);
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
      return Result.error(HandledException(message: camera ? 'cameraIndisponivel' : 'imagemInvalida'));
    }
    final erro = ComunidadeEventoUseCase.validarArquivo(bytes, imagem: true);
    if (erro != null) {
      return Result.error(HandledException(message: erro == 'arquivoTipoInvalido' ? 'imagemInvalida' : erro));
    }
    String? texto;
    if (pedirTexto != null) {
      texto = (await pedirTexto(bytes))?.trim();
      if (texto == null) return const Result.ok(null);
    }
    return comunidadeImagemRepository.enviar(
      comuId,
      tipo: ComunidadeEventoUseCase.tipoArquivo(bytes)!,
      bytes: bytes,
      texto: (texto?.isEmpty ?? true) ? null : texto,
    );
  }

  Future<Result<void>> definirCapa(ComunidadeImagemModel imagem, {required bool capa}) =>
      comunidadeImagemRepository.definirCapa(imagem.cimaId, capa: capa);

  /// Altera o texto da imagem; vazio remove. Sem mudança, não chama a API.
  Future<Result<void>> alterarTexto(ComunidadeImagemModel imagem, String texto) async {
    final novo = texto.trim();
    if (novo == (imagem.texto ?? '')) return const Result.ok(null);
    return comunidadeImagemRepository.alterarTexto(imagem.cimaId, novo);
  }

  Future<Result<void>> excluir(ComunidadeImagemModel imagem) => comunidadeImagemRepository.excluir(imagem.cimaId);
}
