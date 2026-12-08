import 'package:app/config/lembrete_leitura.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('horário do lembrete', () {
    test('grava como HH:mm e lê de volta', () {
      expect(gravarHorarioLembrete((hora: 7, minuto: 5)), '07:05');
      expect(parseHorarioLembrete('07:05'), (hora: 7, minuto: 5));
      expect(parseHorarioLembrete('23:59'), (hora: 23, minuto: 59));
    });

    test('ausente ou inválido é nulo (lembrete desligado)', () {
      for (final valor in [null, '', '7', '24:00', '12:60', 'a:b', '-1:10', '1:2:3']) {
        expect(parseHorarioLembrete(valor), isNull, reason: '$valor');
      }
    });
  });
}
