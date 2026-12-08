/// Guarda, no dispositivo, se a apresentação do app (primeiro acesso) já foi exibida.
abstract class ApresentacaoRepository {
  /// `true` se a apresentação já foi concluída ou pulada neste dispositivo.
  Future<bool> vista();

  /// Grava que a apresentação foi concluída ou pulada.
  Future<void> marcarVista();
}
