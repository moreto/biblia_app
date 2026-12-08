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

  @override
  Future<List<MarcaTexto>> doCapitulo(int versaId, int livrId, int capiNumero) async =>
      decodificar(await _storage.readSecureData(chave(versaId, livrId, capiNumero)));

  @override
  Future<void> salvarCapitulo(int versaId, int livrId, int capiNumero, List<MarcaTexto> marcas) async {
    final key = chave(versaId, livrId, capiNumero);
    if (marcas.isEmpty) return _storage.deleteSecureDataByKey(key);
    return _storage.writeSecureData(SecureStorageModel(key, codificar(marcas)));
  }

  @override
  Future<List<CapituloVersao>> capitulos() async => [
    for (final chave in await _storage.readAllSecureData()) ?capituloDaChave(chave, kReadingHighlights),
  ];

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
