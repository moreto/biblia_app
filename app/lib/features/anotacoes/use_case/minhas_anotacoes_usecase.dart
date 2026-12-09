import 'package:commons/commons.dart';

import '../../../config/texto_busca.dart';
import '../../../config/anotacao_leitura.dart';
import '../../../config/marca_texto.dart';
import '../../../data/model/biblia/livro_model.dart';
import '../../../data/model/biblia/versao_model.dart';
import '../../biblia/biblia_leitura/offline/marcacao_sincronizacao.dart';
import '../../biblia/biblia_leitura/repository/biblia_leitura_repository.dart';
import '../../biblia/biblia_leitura/use_case/biblia_leitura_usecase.dart';

/// Uma anotação da leitura com o capítulo onde está e os nomes para exibir.
typedef AnotacaoItem = ({
  CapituloVersao capitulo,
  AnotacaoTrecho anotacao,

  /// Nome do livro (ou `#livrId`, se os livros não carregaram).
  String livro,

  /// Código da versão (ou vazio, se as versões não carregaram).
  String versao,
});

/// Anotações e tags do aparelho para a tela.
typedef MinhasAnotacoes = ({List<AnotacaoItem> itens, List<TagLeitura> tags});

/// Regras da tela "Minhas anotações" (`/minhas-anotacoes`):
/// - as anotações são as do aparelho (as da leitura), já sincronizadas com a conta: [carregar] sincroniza antes
///   ([MarcacaoSincronizacao]); sem conexão, lista o que está no aparelho;
/// - a lista vai da anotação alterada mais recentemente para a mais antiga;
/// - livros e versões dão os nomes; se não carregarem, a lista aparece com `#livrId` e sem a versão;
/// - [filtrar] por tag e por texto (sem diferenciar acentos e maiúsculas; procura no texto da anotação, no livro e
///   nos nomes das tags);
/// - [excluir] tira a anotação do capítulo (e a sincronização apaga na conta);
/// - tocar abre a leitura no capítulo, na versão da anotação ([destino]).
class MinhasAnotacoesUseCase {
  MinhasAnotacoesUseCase({
    required this.anotacaoArmazenamento,
    required this.bibliaLeituraRepository,
    this.sincronizacao,
  }) {
    Log.print(super.runtimeType);
  }

  /// O armazenamento sincronizado (as exclusões vão para a conta).
  final AnotacaoArmazenamento anotacaoArmazenamento;
  final BibliaLeituraRepository bibliaLeituraRepository;
  final MarcacaoSincronizacao? sincronizacao;

  Future<Result<MinhasAnotacoes>> carregar() async {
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

      final itens = <AnotacaoItem>[];
      for (final c in await anotacaoArmazenamento.capitulos()) {
        for (final anotacao in await anotacaoArmazenamento.doCapitulo(c.versaId, c.livrId, c.capiNumero)) {
          itens.add((
            capitulo: c,
            anotacao: anotacao,
            livro: livros[c.livrId] ?? '#${c.livrId}',
            versao: versoes[c.versaId] ?? '',
          ));
        }
      }
      itens.sort(_ordem);
      return Result.ok((itens: List.unmodifiable(itens), tags: await anotacaoArmazenamento.tags()));
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Itens com a tag [tagId] (todos, se nula) que contêm [texto] (todos, se vazio), na mesma ordem.
  List<AnotacaoItem> filtrar(List<AnotacaoItem> itens, List<TagLeitura> tags, {String? tagId, String texto = ''}) {
    final busca = semAcento(texto.trim());
    final nomes = {for (final t in tags) t.id: semAcento(t.nome)};
    return itens
        .where((item) => tagId == null || item.anotacao.tags.contains(tagId))
        .where(
          (item) =>
              busca.isEmpty ||
              semAcento(item.anotacao.texto).contains(busca) ||
              semAcento(item.livro).contains(busca) ||
              item.anotacao.tags.any((id) => nomes[id]?.contains(busca) ?? false),
        )
        .toList(growable: false);
  }

  /// Tags da anotação, na ordem das [tags] do usuário (ids sem tag cadastrada ficam de fora).
  List<TagLeitura> tagsDe(AnotacaoItem item, List<TagLeitura> tags) =>
      tags.where((t) => item.anotacao.tags.contains(t.id)).toList(growable: false);

  /// Quantas anotações têm a tag (o chip do filtro mostra a quantidade).
  int quantidade(List<AnotacaoItem> itens, String tagId) => itens.where((i) => i.anotacao.tags.contains(tagId)).length;

  /// Tira a anotação do capítulo.
  Future<Result<void>> excluir(AnotacaoItem item) async {
    try {
      final c = item.capitulo;
      final atuais = await anotacaoArmazenamento.doCapitulo(c.versaId, c.livrId, c.capiNumero);
      await anotacaoArmazenamento.salvarCapitulo(c.versaId, c.livrId, c.capiNumero, [
        for (final a in atuais)
          if (a.id != item.anotacao.id) a,
      ]);
      return const Result.ok(null);
    } catch (error) {
      return Result.error(error is Exception ? error : Exception(error.toString()));
    }
  }

  /// Ponto da leitura da anotação: o capítulo, na versão em que ela foi feita.
  LeituraDestino destino(AnotacaoItem item) => LeituraDestino(
    versaId: item.capitulo.versaId,
    livrId: item.capitulo.livrId,
    capiNumero: item.capitulo.capiNumero,
  );

  static int _ordem(AnotacaoItem a, AnotacaoItem b) => b.anotacao.atualizadaEm.compareTo(a.anotacao.atualizadaEm);
}
