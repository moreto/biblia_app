import 'dart:typed_data';

import 'package:commons/commons.dart';
import 'package:dio/dio.dart';

/// Envio do conteúdo de um arquivo para uma URL assinada de armazenamento (ex.: Supabase Storage), fora da API: sem
/// os headers de acesso do app, só o conteúdo e o tipo.
class ArquivoEnvio {
  ArquivoEnvio({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  /// Envia [bytes] com `PUT` em [url], com o `Content-Type` [tipo]. Erro de rede ou resposta fora de 2xx:
  /// `HandledException('arquivoEnvioFalhou')`.
  Future<Result<void>> enviar(
    String url,
    Uint8List bytes,
    String tipo, {
    Duration timeout = const Duration(minutes: 2),
  }) async {
    try {
      await _dio.put<void>(
        url,
        data: Stream.fromIterable([bytes]),
        options: Options(
          headers: {
            Headers.contentTypeHeader: tipo,
            Headers.contentLengthHeader: bytes.length,
            // O arquivo nunca muda (um novo vai para outro caminho): o cache do app não precisa baixar de novo.
            'cache-control': 'max-age=31536000',
            'x-upsert': 'false',
          },
          sendTimeout: timeout,
          receiveTimeout: timeout,
        ),
      );
      return const Result.ok(null);
    } on DioException catch (e) {
      Log.print('envio do arquivo - ${e.type.name} ${e.response?.statusCode ?? '-'}', title: 'ERRO PUT', name: kApi);
      return Result.error(HandledException(message: 'arquivoEnvioFalhou'));
    }
  }
}
