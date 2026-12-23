import 'package:commons/commons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:service/service.dart';

void main() {
  test('a imagem de fundo é baixada da própria API, no servidor do build', () {
    expect(DioProvider.urlOf(ApiCore.fundoImagem), '$kDesHost/v1/fundo/imagem');
    expect(DioProvider.urlOf(ApiCore.fundoAleatorio), '$kDesHost/v1/fundo/aleatorio');
  });
}
