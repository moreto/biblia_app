import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Toda imagem baixada da internet usa o cache em disco (`FotoRemota` ou `FotoCache.provider`, em components).
void main() {
  test('nenhuma tela baixa imagem sem cache', () {
    final semCache = RegExp(r'\b(Image\.network|NetworkImage|FadeInImage)\b');
    final arquivos = ['lib', '../components/lib', '../commons/lib']
        .expand((pasta) => Directory(pasta).listSync(recursive: true))
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    expect(arquivos, isNotEmpty);
    expect([
      for (final f in arquivos)
        if (semCache.hasMatch(f.readAsStringSync())) f.path,
    ], isEmpty);
  });
}
