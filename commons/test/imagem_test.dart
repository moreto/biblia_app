import 'dart:typed_data';

import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('comprimirSync reduz a foto ao lado máximo e recorta a miniatura quadrada, ambas JPEG', () {
    final png = img.encodePng(img.Image(width: 2000, height: 1000));

    final comprimida = Imagem.comprimirSync(png);

    final foto = img.decodeJpg(comprimida.imagem)!;
    final miniatura = img.decodeJpg(comprimida.miniatura)!;
    expect((foto.width, foto.height), (Imagem.ladoImagem, Imagem.ladoImagem ~/ 2));
    expect((miniatura.width, miniatura.height), (Imagem.ladoMiniatura, Imagem.ladoMiniatura));
    expect(comprimida.imagem.length, lessThanOrEqualTo(Imagem.maxBytesImagem));
    expect(comprimida.miniatura.length, lessThanOrEqualTo(Imagem.maxBytesMiniatura));
  });

  test('comprimirSync não amplia foto pequena', () {
    final comprimida = Imagem.comprimirSync(img.encodeJpg(img.Image(width: 300, height: 400)));
    final foto = img.decodeJpg(comprimida.imagem)!;
    expect((foto.width, foto.height), (300, 400));
  });

  test('conteúdo que não é imagem dá FormatException imagemInvalida', () {
    expect(
      () => Imagem.comprimirSync(Uint8List.fromList([1, 2, 3, 4])),
      throwsA(isA<FormatException>().having((e) => e.message, 'message', 'imagemInvalida')),
    );
  });
}
