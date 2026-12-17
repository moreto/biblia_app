import 'package:commons/commons.dart';
import 'package:components/components.dart' show HighlightColor;

import '../../../../../config/marca_texto.dart';
import '../../../../../data/model/biblia/livro_model.dart';
import '../../../../../data/model/biblia/versao_model.dart';
import '../../../../biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import '../../../../biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import '../../../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';

/// Um capítulo com marca-texto, com os nomes para exibir e as marcações dele.
typedef CapituloMarcado = ({
  CapituloVersao capitulo,

  /// Nome do livro (ou `#livrId`, se os livros não carregaram).
  String livro,

  /// Código da versão (ou vazio, se as versões não carregaram).
  String versao,
  List<MarcaTexto> marcas,
});

/// Resumo do marca-texto: totais, quantas marcações de cada cor e os capítulos, do marcado por último para o
/// primeiro.
typedef ResumoMarcacoes = ({
  int marcacoes,
  int versiculos,
  int capitulos,
  Map<HighlightColor, int> porCor,
  List<CapituloMarcado> recentes,
});

/// Regras do card "Marcações do texto" da dashboard:
/// - as marcações são as do aparelho (as da leitura), já sincronizadas com a conta: [carregar] sincroniza antes
///   ([MarcacaoSincronizacao]); sem conexão, resume o que está no aparelho;
/// - livros e versões dão os nomes; se não carregarem, aparecem `#livrId` e nenhuma versão;
/// - os capítulos vêm na ordem inversa do índice do aparelho (o primeiro marcado por último vem antes);
/// - tocar num capítulo abre a leitura nele, na versão das marcações ([destino]).
class MarcacoesResumoUseCase {
  MarcacoesResumoUseCase({
    required this.marcaTextoArmazenamento,
    required this.bibliaLeituraRepository,
    this.sincronizacao,
  });

  final MarcaTextoArmazenamento marcaTextoArmazenamento;
  final BibliaLeituraRepository bibliaLeituraRepository;
  final MarcacaoSincronizacao? sincronizacao;

  /// Quantos capítulos o card mostra.
  static const kRecentes = 3;

  Future<Result<ResumoMarcacoes>> carregar() async {
    try {
      await sincronizacao?.sincronizar();

      final livros = switch (await bibliaLeituraRepository.livros()) {
        Ok<List<LivroModel>>(value: final value) => {for (final l in value) l.livrId: l.livrNome},
        Error() => const <int, String>{},
      };
      final versoes = switch (await bibliaLeituraRepository.versoes()) {
        Ok<List<VersaoModel>>(value: final value) => {for (final v in value) v.versaId: v.versaCodigo},
        Error() => const <int, String>{},
      };

      final capitulos = <CapituloMarcado>[];
      for (final c in (await marcaTextoArmazenamento.capitulos()).reversed) {
        final marcas = await marcaTextoArmazenamento.doCapitulo(c.versaId, c.livrId, c.capiNumero);
        if (marcas.isEmpty) continue;
        capitulos.add((
          capitulo: c,
          livro: livros[c.livrId] ?? '#${c.livrId}',
          versao: versoes[c.versaId] ?? '',
          marcas: marcas,
        ));
      }
      return Result.ok(resumir(capitulos));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Totais de [capitulos] (já na ordem de exibição) e os [kRecentes] primeiros.
  static ResumoMarcacoes resumir(List<CapituloMarcado> capitulos) {
    final porCor = <HighlightColor, int>{};
    var marcacoes = 0;
    var versiculos = 0;
    for (final c in capitulos) {
      marcacoes += c.marcas.length;
      versiculos += {for (final m in c.marcas) m.versId}.length;
      for (final m in c.marcas) {
        porCor[m.cor] = (porCor[m.cor] ?? 0) + 1;
      }
    }
    return (
      marcacoes: marcacoes,
      versiculos: versiculos,
      capitulos: capitulos.length,
      porCor: Map.unmodifiable(porCor),
      recentes: List.unmodifiable(capitulos.take(kRecentes)),
    );
  }

  /// Ponto da leitura do capítulo, na versão em que foi marcado.
  LeituraDestino destino(CapituloMarcado c) =>
      LeituraDestino(versaId: c.capitulo.versaId, livrId: c.capitulo.livrId, capiNumero: c.capitulo.capiNumero);
}
