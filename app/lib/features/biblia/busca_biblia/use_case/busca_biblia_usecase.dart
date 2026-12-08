import 'package:commons/commons.dart';
import 'package:service/service.dart';

import '../../../../config/texto_busca.dart';
import '../../../../data/model/biblia/livro_model.dart';
import '../../../../data/model/biblia/versao_model.dart';
import '../../../../data/model/biblia/versiculo_texto_model.dart';
import '../../biblia_leitura/use_case/biblia_leitura_usecase.dart';
import '../repository/busca_biblia_repository.dart';

/// Uma página da busca: os versículos e se pode haver mais ([temMais]: a página veio cheia).
typedef PaginaBusca = ({List<VersiculoTextoModel> versiculos, bool temMais});

/// Regras da tela "Buscar na Bíblia" (`/busca-biblia`):
/// - a busca é na versão escolhida pelo usuário (a mesma da leitura, via [BibliaLeituraUseCase.versaoInicial]);
///   trocar a versão aqui também a salva para a leitura;
/// - o texto vale sem os espaços das pontas e precisa ter de [textoMin] a [textoMax] caracteres ([textoValido]),
///   os mesmos limites da API;
/// - opcionalmente, só num livro;
/// - os resultados vêm na ordem da Bíblia, em páginas de [tamanhoPagina]; [buscar] com `offset` traz a próxima;
/// - [trechos] divide o versículo para destacar as ocorrências do texto, sem diferenciar acentos e maiúsculas;
/// - tocar abre a leitura no versículo, na versão da busca ([destino]).
class BuscaBibliaUseCase {
  BuscaBibliaUseCase({required this.buscaBibliaRepository, required this.bibliaLeituraUseCase}) {
    Log.print(super.runtimeType);
  }

  static const textoMin = 2;
  static const textoMax = 100;
  static const tamanhoPagina = 50;

  final BuscaBibliaRepository buscaBibliaRepository;

  /// Versões, livros e preferência de versão, compartilhadas com a leitura.
  final BibliaLeituraUseCase bibliaLeituraUseCase;

  Future<Result<List<VersaoModel>>> versoes() => bibliaLeituraUseCase.versoes();

  Future<Result<List<LivroModel>>> livros() => bibliaLeituraUseCase.livros();

  VersaoModel? versaoInicial(List<VersaoModel> versoes) => bibliaLeituraUseCase.versaoInicial(versoes);

  void salvarVersao(VersaoModel versao) => bibliaLeituraUseCase.salvarVersao(versao);

  bool textoValido(String texto) {
    final t = texto.trim();
    return t.length >= textoMin && t.length <= textoMax;
  }

  Future<Result<PaginaBusca>> buscar(int versaId, String texto, {int? livrId, int offset = 0}) async {
    if (!textoValido(texto)) return Result.error(HandledException(message: 'buscaTextoInvalido'));
    final result = await buscaBibliaRepository.buscar(
      versaId,
      texto.trim(),
      livrId: livrId,
      limite: tamanhoPagina,
      offset: offset,
    );
    return switch (result) {
      Ok(value: final versiculos) => Result.ok((
        versiculos: List.unmodifiable(versiculos),
        temMais: versiculos.length >= tamanhoPagina,
      )),
      Error(error: final error) when _semRegistros(error) => const Result.ok((versiculos: [], temMais: false)),
      Error(error: final error) => Result.error(error),
    };
  }

  /// O [texto] do versículo dividido em trechos; `destaque` marca as ocorrências de [busca].
  List<({String texto, bool destaque})> trechos(String texto, String busca) {
    final alvo = semAcento(busca.trim());
    if (alvo.isEmpty) return [(texto: texto, destaque: false)];
    // A normalização troca um caractere por um, então as posições valem no texto original.
    final base = semAcento(texto);
    final partes = <({String texto, bool destaque})>[];
    var inicio = 0;
    while (true) {
      final i = base.indexOf(alvo, inicio);
      if (i < 0) break;
      if (i > inicio) partes.add((texto: texto.substring(inicio, i), destaque: false));
      partes.add((texto: texto.substring(i, i + alvo.length), destaque: true));
      inicio = i + alvo.length;
    }
    if (inicio < texto.length) partes.add((texto: texto.substring(inicio), destaque: false));
    return partes;
  }

  LeituraDestino destino(int versaId, VersiculoTextoModel versiculo) => LeituraDestino(
    versaId: versaId,
    livrId: versiculo.livrId,
    capiNumero: versiculo.capiNumero,
    versNumero: versiculo.versNumero,
  );

  static bool _semRegistros(Exception error) =>
      (error is HttpServiceException && error.message == 'registroNaoEncontrado') ||
      (error is HandledException && error.message == 'registroNaoEncontrado');
}
