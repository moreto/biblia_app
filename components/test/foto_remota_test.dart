import 'package:cached_network_image/cached_network_image.dart';
import 'package:components/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const base = 'https://x.supabase.co/storage/v1/object/sign/arquivos/usuarios/7/a.jpg';

  test('a chave do cache é o caminho da URL, sem o token', () {
    expect(FotoCache.chaveFoto('$base?token=1'), '/storage/v1/object/sign/arquivos/usuarios/7/a.jpg');
  });

  test('token novo usa a mesma imagem do cache; arquivo novo, outra', () {
    expect(FotoCache.provider('$base?token=1'), isA<CachedNetworkImageProvider>());
    expect(FotoCache.provider('$base?token=1'), FotoCache.provider('$base?token=2'));
    expect(
      FotoCache.provider('$base?token=1'),
      isNot(FotoCache.provider('${base.replaceAll('a.jpg', 'b.jpg')}?token=1')),
    );
  });
}
