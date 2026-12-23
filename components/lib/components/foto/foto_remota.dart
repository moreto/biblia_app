import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:material_ui/material_ui.dart';

/// Imagens do app (capa e arquivos dos eventos, foto do perfil), baixadas direto do Supabase Storage pela URL assinada que a API devolve.
///
/// A URL muda a cada resposta (o `token` vence), mas o arquivo nunca muda: foto nova vai para um caminho novo. Por
/// isso o cache em disco usa como chave só o caminho ([chaveFoto]); a foto é baixada uma vez e só de novo quando é
/// trocada no Storage.
abstract final class FotoCache {
  /// Chave do cache: o caminho da URL, sem o `token` (`/storage/v1/object/sign/arquivos/usuarios/<usuaId>/<uuid>.jpg`).
  static String chaveFoto(String url) => Uri.tryParse(url)?.path ?? url;

  /// Baixa a imagem para o cache em disco sem mostrá-la (ex.: o fundo do login, durante o splash): depois, a
  /// [FotoRemota] com a mesma [url] abre direto do disco. Já em cache, não baixa de novo.
  /// Lança se o download falhar.
  static Future<void> baixar(String url) => DefaultCacheManager().getSingleFile(url, key: chaveFoto(url));

  /// [ImageProvider] com cache em disco, para `CircleAvatar.backgroundImage` e afins.
  static ImageProvider provider(String url) => CachedNetworkImageProvider(url, cacheKey: chaveFoto(url));
}

/// Foto da [url] com cache em disco ([FotoCache]). Enquanto baixa, mostra [carregando] (ou a cor de fundo do tema); se falhar,
/// [erro] (ou nada).
class FotoRemota extends StatelessWidget {
  const FotoRemota({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.carregando,
    this.erro,
  });

  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Widget? carregando;
  final Widget? erro;

  @override
  Widget build(BuildContext context) {
    return CachedNetworkImage(
      imageUrl: url,
      cacheKey: FotoCache.chaveFoto(url),
      fit: fit,
      width: width,
      height: height,
      fadeInDuration: const Duration(milliseconds: 150),
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) => carregando ?? ColoredBox(color: Theme.of(context).colorScheme.surfaceContainer),
      errorWidget: (context, url, error) => erro ?? const SizedBox.shrink(),
    );
  }
}
