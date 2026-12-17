import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Foto pronta para enviar: [imagem] (JPEG, lado maior até [Imagem.ladoImagem]) e [miniatura] (JPEG quadrado, lado
/// [Imagem.ladoMiniatura]), ambas dentro dos limites da API.
class ImagemComprimida {
  const ImagemComprimida({required this.imagem, required this.miniatura});

  final Uint8List imagem;
  final Uint8List miniatura;
}

/// Compressão das fotos (perfil do usuário) antes de enviar à API, como no orgnzr.
///
/// A API aceita foto até 2 MB e miniatura até 128 KB (JPEG, PNG ou WEBP). Aqui a foto vira JPEG redimensionado e a
/// miniatura é recortada no centro, para ficar bonita nos avatares. Roda em outro isolate para não travar a tela.
abstract final class Imagem {
  static const int ladoImagem = 1024;
  static const int ladoMiniatura = 240;
  static const int qualidadeImagem = 65;
  static const int qualidadeMiniatura = 70;
  static const int maxBytesImagem = 2 * 1024 * 1024;
  static const int maxBytesMiniatura = 128 * 1024;

  /// Comprime [bytes] (qualquer formato que o pacote `image` leia: JPEG, PNG, WebP; HEIC não).
  /// Lança [FormatException] (`imagemInvalida`) se não conseguir ler a imagem.
  static Future<ImagemComprimida> comprimir(Uint8List bytes) => Isolate.run(() => comprimirSync(bytes));

  /// Versão síncrona de [comprimir] (usada nos testes e dentro do isolate).
  static ImagemComprimida comprimirSync(Uint8List bytes) {
    final original = img.decodeImage(bytes);
    if (original == null) throw const FormatException('imagemInvalida');
    // aplica a orientação EXIF (fotos de celular) antes de redimensionar
    final orientada = img.bakeOrientation(original);

    final imagem = _jpegAte(_reduzir(orientada, ladoImagem), qualidadeImagem, maxBytesImagem);
    final quadrado = img.copyResizeCropSquare(orientada, size: ladoMiniatura, interpolation: img.Interpolation.average);
    final miniatura = _jpegAte(quadrado, qualidadeMiniatura, maxBytesMiniatura);

    return ImagemComprimida(imagem: imagem, miniatura: miniatura);
  }

  static img.Image _reduzir(img.Image imagem, int lado) {
    if (imagem.width <= lado && imagem.height <= lado) return imagem;
    return imagem.width >= imagem.height
        ? img.copyResize(imagem, width: lado, interpolation: img.Interpolation.average)
        : img.copyResize(imagem, height: lado, interpolation: img.Interpolation.average);
  }

  /// Codifica em JPEG baixando a qualidade (e, no limite, o tamanho) até caber em [maxBytes].
  static Uint8List _jpegAte(img.Image imagem, int qualidade, int maxBytes) {
    var atual = imagem;
    var q = qualidade;
    while (true) {
      final jpeg = img.encodeJpg(atual, quality: q);
      if (jpeg.length <= maxBytes) return jpeg;
      if (q > 40) {
        q -= 10;
      } else {
        atual = img.copyResize(atual, width: (atual.width * 0.8).round());
      }
    }
  }
}
