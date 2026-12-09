import 'package:app/data/model/biblia/versao_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VersaoModel', () {
    test('lê o idioma em camelCase e snake_case e o devolve no toJson', () {
      final camel = VersaoModel.fromJson({
        'versaId': 7,
        'versaCodigo': 'BES',
        'versaNome': 'La Biblia en Español Sencillo',
        'versaIdioma': 'es',
      });
      final snake = VersaoModel.fromJson({
        'versa_id': 5,
        'versa_codigo': 'KJV',
        'versa_nome': 'King James Version',
        'versa_idioma': 'en',
      });

      expect(camel.versaIdioma, 'es');
      expect(snake.versaIdioma, 'en');
      expect(camel.toJson(), {
        'versaId': 7,
        'versaCodigo': 'BES',
        'versaNome': 'La Biblia en Español Sencillo',
        'versaIdioma': 'es',
      });
    });

    test('sem idioma (API ou cache anteriores à coluna) fica nulo e não vai no toJson', () {
      final versao = VersaoModel.fromJson({'versaId': 3, 'versaCodigo': 'ARC', 'versaNome': 'Almeida'});

      expect(versao.versaIdioma, isNull);
      expect(versao.toJson().containsKey('versaIdioma'), isFalse);
    });
  });
}
