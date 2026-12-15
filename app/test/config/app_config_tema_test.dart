import 'package:app/config/app_config.dart';
import 'package:app/config/leitura_preferencia.dart';
import 'package:app/config/tema_preferencia.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig tema', () {
    test('grava e lê cada tema, compatível com o ThemeMode já gravado', () {
      for (final tema in TemaApp.values) {
        expect(AppConfig.parseTema(AppConfig.gravarTema(tema)), tema);
      }
      expect(AppConfig.gravarTema(TemaApp.escuro), 'dark');
      expect(AppConfig.parseTema('light'), TemaApp.claro);
      expect(AppConfig.parseTema(null), TemaApp.sistema);
      expect(AppConfig.parseTema('xpto'), TemaApp.sistema);
    });

    test('creme usa o modo claro do MaterialApp', () {
      expect(TemaApp.creme.mode, ThemeMode.light);
    });

    test('é a TemaPreferencia dos use cases: setTema troca o tema e o modo e avisa quem escuta', () {
      final TemaPreferencia preferencia = AppConfig();
      final config = preferencia as AppConfig;
      var avisos = 0;
      config.addListener(() => avisos++);

      preferencia.setTema(TemaApp.creme);
      expect(preferencia.tema, TemaApp.creme);
      expect(config.mode, ThemeMode.light);

      preferencia.setTema(TemaApp.creme);
      expect(avisos, 1, reason: 'o mesmo tema não avisa de novo');

      preferencia.setTema(TemaApp.escuro);
      expect(config.mode, ThemeMode.dark);
      expect(avisos, 2);
    });
  });
}
