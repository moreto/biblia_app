/// Música de `biblia.musica` (com o gênero de `biblia.musica_genero`), como devolvida por
/// `GET /v1/musica/aleatoria`. Inspiração e links das plataformas podem vir nulos; [referencias] são as passagens
/// citadas pela música (vazia se não houver).
class MusicaModel {
  const MusicaModel({
    required this.musiId,
    required this.musiNome,
    required this.musiArtista,
    required this.mgenNome,
    this.musiInspiracao,
    this.musiSpotify,
    this.musiDeezer,
    this.musiAppleMusic,
    this.referencias = const [],
  });

  final int musiId;
  final String musiNome;
  final String musiArtista;
  final String mgenNome;
  final String? musiInspiracao;
  final String? musiSpotify;
  final String? musiDeezer;
  final String? musiAppleMusic;
  final List<MusicaReferencia> referencias;

  factory MusicaModel.fromJson(Map<String, dynamic> json) => MusicaModel(
    musiId: ((json['musiId'] ?? json['musi_id']) as num).toInt(),
    musiNome: (json['musiNome'] ?? json['musi_nome']) as String,
    musiArtista: (json['musiArtista'] ?? json['musi_artista']) as String,
    mgenNome: (json['mgenNome'] ?? json['mgen_nome']) as String,
    musiInspiracao: (json['musiInspiracao'] ?? json['musi_inspiracao']) as String?,
    musiSpotify: (json['musiSpotify'] ?? json['musi_spotify']) as String?,
    musiDeezer: (json['musiDeezer'] ?? json['musi_deezer']) as String?,
    musiAppleMusic: (json['musiAppleMusic'] ?? json['musi_apple_music']) as String?,
    referencias: [
      for (final r in (json['referencias'] as List?) ?? const []) MusicaReferencia.fromJson(r as Map<String, dynamic>),
    ],
  );

  Map<String, dynamic> toJson() => {
    'musiId': musiId,
    'musiNome': musiNome,
    'musiArtista': musiArtista,
    'mgenNome': mgenNome,
    'musiInspiracao': musiInspiracao,
    'musiSpotify': musiSpotify,
    'musiDeezer': musiDeezer,
    'musiAppleMusic': musiAppleMusic,
    'referencias': [for (final r in referencias) r.toJson()],
  };
}

/// Passagem citada por uma música (`biblia.musica_referencia`): livro, capítulo e faixa de versículos, independente
/// da versão.
class MusicaReferencia {
  const MusicaReferencia({
    required this.livrId,
    required this.livrNome,
    this.livrAbrev,
    required this.capiNumero,
    required this.versiculoInicio,
    required this.versiculoFim,
  });

  final int livrId;
  final String livrNome;
  final String? livrAbrev;
  final int capiNumero;
  final int versiculoInicio;
  final int versiculoFim;

  /// "Salmos 23:1-4", ou "Salmos 23:6" quando é um versículo só.
  String get texto => '$livrNome $capiNumero:$versiculoInicio${versiculoFim > versiculoInicio ? '-$versiculoFim' : ''}';

  factory MusicaReferencia.fromJson(Map<String, dynamic> json) {
    int inteiro(String camel, String snake) => ((json[camel] ?? json[snake]) as num).toInt();
    return MusicaReferencia(
      livrId: inteiro('livrId', 'livr_id'),
      livrNome: (json['livrNome'] ?? json['livr_nome']) as String,
      livrAbrev: (json['livrAbrev'] ?? json['livr_abrev']) as String?,
      capiNumero: inteiro('capiNumero', 'capi_numero'),
      versiculoInicio: inteiro('mrefVersiculoInicio', 'mref_versiculo_inicio'),
      versiculoFim: inteiro('mrefVersiculoFim', 'mref_versiculo_fim'),
    );
  }

  Map<String, dynamic> toJson() => {
    'livrId': livrId,
    'livrNome': livrNome,
    'livrAbrev': livrAbrev,
    'capiNumero': capiNumero,
    'mrefVersiculoInicio': versiculoInicio,
    'mrefVersiculoFim': versiculoFim,
  };
}

/// Plataforma de streaming com link para a música; [icone] é a chave em `IconsMap.mdiIcons`.
enum MusicaPlataforma {
  spotify('Spotify', 'spotify'),
  deezer('Deezer', 'music-circle'),
  appleMusic('Apple Music', 'apple');

  const MusicaPlataforma(this.nome, this.icone);

  /// Nome da marca (não é traduzido).
  final String nome;
  final String icone;
}

/// Link de uma música em uma [MusicaPlataforma].
class MusicaLink {
  const MusicaLink({required this.plataforma, required this.url});

  final MusicaPlataforma plataforma;
  final Uri url;
}
