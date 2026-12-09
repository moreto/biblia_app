import 'package:commons/commons.dart';
import 'package:service/service.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../config/compartilhamento.dart';
import '../../../../../data/model/musica/musica_model.dart';
import '../repository/musica_repository.dart';

/// Abre [url] fora do app; devolve `false` se nenhum app/navegador aceitar o link.
typedef AbrirUrl = Future<bool> Function(Uri url);

Future<bool> _abrirExterno(Uri url) => launchUrl(url, mode: LaunchMode.externalApplication);

/// Regras do card "Música" da dashboard e da home: sorteio ([aleatoria]), links das plataformas ([links],
/// [abrirLink]) e compartilhamento ([compartilhar], com a mensagem opcional antes da música; só com
/// [compartilhamento]).
class MusicaUseCase {
  MusicaUseCase({required this.musicaRepository, AbrirUrl? abrirUrl, this.compartilhamento})
    : _abrirUrl = abrirUrl ?? _abrirExterno;

  final MusicaRepository musicaRepository;
  final AbrirUrl _abrirUrl;
  final Compartilhamento? compartilhamento;

  bool get compartilhamentoDisponivel => compartilhamento != null;

  /// Texto compartilhado: a [mensagem] (se houver), "nome - artista" e os links válidos, um por linha
  /// ("Spotify: https://...").
  String textoCompartilhado(MusicaModel musica, {String? mensagem}) {
    final corpo = [
      '${musica.musiNome.trim()} - ${musica.musiArtista.trim()}',
      for (final link in links(musica)) '${link.plataforma.nome}: ${link.url}',
    ].join('\n');
    final limpa = mensagem?.trim() ?? '';
    return limpa.isEmpty ? corpo : '$limpa\n\n$corpo';
  }

  /// Abre o compartilhamento do sistema com a música (o nome vai como assunto); falha só vai para o log.
  Future<void> compartilhar(MusicaModel musica, {String? mensagem}) async {
    try {
      await compartilhamento?.compartilhar(textoCompartilhado(musica, mensagem: mensagem), assunto: musica.musiNome);
    } catch (e) {
      Log.print('compartilhamento falhou: $e');
    }
  }

  /// Sorteia uma música. A API responde 404 `registroNaoEncontrado` quando não há músicas cadastradas;
  /// esse caso vira `nenhumaMusicaCadastrada`, para o card não mostrar uma mensagem genérica.
  Future<Result<MusicaModel>> aleatoria() async {
    final result = await musicaRepository.aleatoria();
    switch (result) {
      case Ok<MusicaModel>():
        return Result.ok(result.value);
      case Error<MusicaModel>(error: final error):
        if (_semMusicas(error)) {
          return Result.error(HandledException(message: 'nenhumaMusicaCadastrada'));
        }
        return Result.error(error);
    }
  }

  /// Links válidos (http/https) da música, na ordem de [MusicaPlataforma]; links nulos, vazios ou
  /// malformados são ignorados.
  List<MusicaLink> links(MusicaModel musica) => [
    for (final (plataforma, link) in [
      (MusicaPlataforma.spotify, musica.musiSpotify),
      (MusicaPlataforma.deezer, musica.musiDeezer),
      (MusicaPlataforma.appleMusic, musica.musiAppleMusic),
    ])
      if (_url(link) case final url?) MusicaLink(plataforma: plataforma, url: url),
  ];

  /// Inspiração da música sem espaços nas pontas; nulo quando não há texto.
  String? inspiracao(MusicaModel musica) {
    final texto = musica.musiInspiracao?.trim();
    return (texto == null || texto.isEmpty) ? null : texto;
  }

  /// Abre o link da plataforma no app correspondente (ou no navegador).
  /// Falha vira `naoFoiPossivelAbrirLink`.
  Future<Result<void>> abrirLink(MusicaLink link) async {
    try {
      if (await _abrirUrl(link.url)) return const Result.ok(null);
    } catch (error) {
      Log.print(error.toString(), name: kApp, title: 'Erro');
    }
    return Result.error(HandledException(message: 'naoFoiPossivelAbrirLink'));
  }

  static Uri? _url(String? link) {
    final texto = link?.trim();
    if (texto == null || texto.isEmpty) return null;
    final url = Uri.tryParse(texto);
    if (url == null || !(url.isScheme('http') || url.isScheme('https')) || url.host.isEmpty) return null;
    return url;
  }

  static bool _semMusicas(Exception error) =>
      (error is HttpServiceException && error.message == kRegistroNaoEncontrado) ||
      (error is HandledException && error.message == kRegistroNaoEncontrado);

  static const kRegistroNaoEncontrado = 'registroNaoEncontrado';
}
