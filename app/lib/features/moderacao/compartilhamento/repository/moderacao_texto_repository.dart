import 'package:commons/commons.dart';

/// Conferência, sem gravar, de um texto que sai do app por outro caminho (`POST /v1/moderacao/texto`).
abstract class ModeracaoTextoRepository {
  /// Devolve o texto limpo pela API; erro 400 `textoNaoPermitido` ou `dadosInvalidos` quando recusado.
  Future<Result<String>> verificar(String texto);
}
