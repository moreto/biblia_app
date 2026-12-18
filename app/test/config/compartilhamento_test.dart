import 'dart:io';

import 'package:app/config/compartilhamento.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todo texto compartilhado termina com o nome do app e o link de instalação', () async {
    const canal = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    Object? enviado;
    messenger.setMockMethodCallHandler(canal, (call) async {
      enviado = call.arguments;
      return 'ok';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(canal, null));

    await const CompartilhamentoSistema().compartilhar('João 3:16\n', assunto: 'Versículo');

    expect((enviado! as Map)['text'], 'João 3:16\n\nBíblia Revelata\nhttps://revelata-api.vercel.app/app');
    expect((enviado! as Map)['subject'], 'Versículo');
  });

  test('nenhuma tela compartilha direto pelo plugin, sem o nome e o link do app', () {
    final diretos = [
      for (final arquivo in Directory('lib').listSync(recursive: true).whereType<File>())
        if (arquivo.path.endsWith('.dart') && arquivo.readAsStringSync().contains('SharePlus')) arquivo.path,
    ]..sort();
    // o arquivo .ics da agenda leva o nome e o link na descrição do evento
    expect(diretos, ['lib/config/agenda_dispositivo.dart', 'lib/config/compartilhamento.dart']);
  });
}
