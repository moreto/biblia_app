import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../../config/compartilhamento.dart';
import '../../../../../data/model/versiculo/versiculo_model.dart';
import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../repository/versiculo_repository.dart';

/// Regras do card "Versículo" da dashboard e da home: sorteio ([aleatorio]) e compartilhamento ([compartilhar], com a
/// mensagem opcional antes do versículo, como na leitura; só com [compartilhamento]).
///
/// O sorteio é sempre no idioma do app (a API filtra pelo header `x-idioma`): na versão escolhida na leitura
/// ([versaoSelecionada]), se ela for desse idioma; senão, entre todas as versões do idioma.
class VersiculoUseCase {
  VersiculoUseCase({required this.versiculoRepository, this.compartilhamento, int? Function()? versaoSelecionada})
    : _versaoSelecionada = versaoSelecionada ?? (() => null);

  final VersiculoRepository versiculoRepository;
  final Compartilhamento? compartilhamento;
  final int? Function() _versaoSelecionada;

  bool get compartilhamentoDisponivel => compartilhamento != null;

  /// Referência do versículo ao compartilhar, com a versão: "João 3:16 ARC".
  static String referencia(VersiculoModel versiculo) =>
      '${versiculo.livrNome} ${versiculo.capiNumero}:${versiculo.versNumero} ${versiculo.versaCodigo}'.trim();

  /// Onde a leitura abre ao tocar no versículo: livro, capítulo e versículo, sem a versão, para abrir na versão
  /// que o usuário tem selecionada na leitura.
  static LeituraDestino destino(VersiculoModel versiculo) =>
      LeituraDestino(livrId: versiculo.livrId, capiNumero: versiculo.capiNumero, versNumero: versiculo.versNumero);

  /// Abre o compartilhamento do sistema com o versículo; falha só vai para o log.
  Future<void> compartilhar(VersiculoModel versiculo, {String? mensagem}) async {
    try {
      await compartilhamento?.compartilhar(
        BibliaLeituraUseCase.textoCompartilhado(versiculo.versTexto, referencia(versiculo), mensagem: mensagem),
      );
    } catch (e) {
      Log.print('compartilhamento falhou: $e');
    }
  }

  /// Sorteia um versículo. A API responde 404 `registroNaoEncontrado` quando não há versículos cadastrados;
  /// esse caso vira `nenhumVersiculoCadastrado`, para o card não mostrar uma mensagem genérica.
  Future<Result<VersiculoModel>> aleatorio() async {
    final result = await versiculoRepository.aleatorio(versaId: _versaoSelecionada());
    switch (result) {
      case Ok<VersiculoModel>():
        return Result.ok(result.value);
      case Error<VersiculoModel>(error: final error):
        if (_semVersiculos(error)) {
          return Result.error(HandledException(message: 'nenhumVersiculoCadastrado'));
        }
        return Result.error(error);
    }
  }

  static bool _semVersiculos(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
