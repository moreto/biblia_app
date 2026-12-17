import 'dart:convert';

import 'package:commons/commons.dart';
import 'package:components/components.dart' show HighlightColor;

/// Capítulo de uma versão: a unidade em que o marca-texto e as anotações são guardados e sincronizados.
typedef CapituloVersao = ({int versaId, int livrId, int capiNumero});

/// Capítulo da chave `prefixo:versaId:livrId:capiNumero` do secure storage; nulo se a chave for de outro prefixo
/// ou estiver fora do formato.
CapituloVersao? capituloDaChave(String chave, String prefixo) {
  if (!chave.startsWith('$prefixo:')) return null;
  final partes = chave.substring(prefixo.length + 1).split(':').map(int.tryParse).toList();
  if (partes.length != 3 || partes.any((p) => p == null || p < 1)) return null;
  return (versaId: partes[0]!, livrId: partes[1]!, capiNumero: partes[2]!);
}

/// Índice dos capítulos com dados de um tipo ([prefixo]: marca-texto ou anotações) no aparelho, numa chave própria
/// (`prefixo:indice`, que não é chave de capítulo para [capituloDaChave]).
///
/// Listar pelo `readAll` do secure storage é frágil: ele decifra todos os valores guardados e, se um falhar (no
/// Android, por exemplo), não devolve nada e o erro some. O índice é lido com um `read` só.
/// - Sem índice (dados gravados antes dele): monta pelo `readAll` e grava o índice, se achou capítulos.
/// - [atualizar] inclui ou tira o capítulo a cada gravação; as alterações do mesmo [prefixo] passam uma por vez,
///   para duas gravações seguidas não perderem capítulos.
class IndiceCapitulos {
  IndiceCapitulos(this._storage, this.prefixo);

  final BBSecureStorage _storage;
  final String prefixo;

  /// Fila das alterações por prefixo (os armazenamentos locais têm mais de uma instância no app).
  static final _filas = <String, Future<void>>{};

  String get chave => '$prefixo:indice';

  Future<List<CapituloVersao>> ler() async {
    final json = await _storage.readSecureData(chave);
    if (json != null && json.isNotEmpty) return _decodificar(json);

    final legado = [for (final k in await _storage.readAllSecureData()) ?capituloDaChave(k, prefixo)];
    if (legado.isNotEmpty) await _gravar(legado);
    return legado;
  }

  /// Inclui ([presente]) ou tira o capítulo [c] do índice.
  Future<void> atualizar(CapituloVersao c, {required bool presente}) {
    final anterior = _filas[prefixo] ?? Future<void>.value();
    final proxima = anterior.then((_) async {
      final atuais = await ler();
      final contem = atuais.contains(c);
      if (presente == contem) return;
      await _gravar(
        presente
            ? [...atuais, c]
            : [
                for (final a in atuais)
                  if (a != c) a,
              ],
      );
    });
    // Um erro não trava as próximas alterações.
    _filas[prefixo] = proxima.catchError((_) {});
    return proxima;
  }

  Future<void> _gravar(List<CapituloVersao> capitulos) => capitulos.isEmpty
      ? _storage.writeSecureData(SecureStorageModel(chave, '[]'))
      : _storage.writeSecureData(
          SecureStorageModel(
            chave,
            jsonEncode([for (final c in capitulos) '${c.versaId}:${c.livrId}:${c.capiNumero}']),
          ),
        );

  List<CapituloVersao> _decodificar(String json) {
    try {
      final lista = jsonDecode(json);
      if (lista is! List) return const [];
      return [
        for (final item in lista)
          if (item is String) ?capituloDaChave('$prefixo:$item', prefixo),
      ];
    } on FormatException {
      return const [];
    }
  }
}

/// Trecho pintado com o marca-texto num versículo: de [inicio] a [fim] (exclusivo) no texto do versículo.
typedef MarcaTexto = ({int versId, int inicio, int fim, HighlightColor cor});

/// Onde ficam as marcações do marca-texto da leitura, por versão e capítulo (o texto, e as posições, mudam de
/// uma versão para outra).
///
/// Ficam no aparelho e valem com ou sem login; com login, a `MarcacaoSincronizacao` as envia à API.
abstract interface class MarcaTextoArmazenamento {
  /// Marcações do capítulo; lista vazia se não houver.
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero);

  /// Substitui as marcações do capítulo (lista vazia apaga).
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas);

  /// Capítulos com marcações no aparelho.
  Future<List<CapituloVersao>> capitulos();
}

/// [MarcaTextoArmazenamento] em secure storage: uma chave por capítulo com as marcações em JSON.
class MarcaTextoArmazenamentoLocal implements MarcaTextoArmazenamento {
  MarcaTextoArmazenamentoLocal({BBSecureStorage? storage}) : _storage = storage ?? BBSecureStorage();

  final BBSecureStorage _storage;

  static String chave(int versaId, int livrId, int capiNumero) => '$kReadingHighlights:$versaId:$livrId:$capiNumero';

  /// Capítulo com dados e fora do índice (gravado antes dele) entra no índice ao ser lido.
  @override
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) async {
    final lista = decodificar(await _storage.readSecureData(chave(versaId, livrId, capiNumero)));
    if (lista.isNotEmpty) {
      await _indice.atualizar((versaId: versaId, livrId: livrId, capiNumero: capiNumero), presente: true);
    }
    return lista;
  }

  /// Capítulos com marcações ([IndiceCapitulos]).
  late final _indice = IndiceCapitulos(_storage, kReadingHighlights);

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas) async {
    final key = chave(versaId, livrId, capiNumero);
    if (marcas.isEmpty) {
      await _storage.deleteSecureDataByKey(key);
    } else {
      await _storage.writeSecureData(SecureStorageModel(key, codificar(marcas)));
    }
    await _indice.atualizar((versaId: versaId, livrId: livrId, capiNumero: capiNumero), presente: marcas.isNotEmpty);
  }

  @override
  Future<List<CapituloVersao>> capitulos() => _indice.ler();

  static String codificar(List<MarcaTexto> marcas) => jsonEncode([
    for (final m in marcas) {'v': m.versId, 'i': m.inicio, 'f': m.fim, 'c': m.cor.name},
  ]);

  /// Marcações do JSON gravado; ausente, inválido ou com itens inválidos vira lista vazia (ou sem esses itens).
  static List<MarcaTexto> decodificar(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      final lista = jsonDecode(json);
      if (lista is! List) return const [];
      return [
        for (final item in lista)
          if (item case {'v': final int v, 'i': final int i, 'f': final int f, 'c': final String c}
              when f > i && HighlightColor.values.any((cor) => cor.name == c))
            (versId: v, inicio: i, fim: f, cor: HighlightColor.values.byName(c)),
      ];
    } on FormatException {
      return const [];
    }
  }
}
