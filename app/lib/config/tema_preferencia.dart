import 'leitura_preferencia.dart';

/// Tema do app (sistema, claro, creme ou escuro), guardado entre as aberturas do app.
///
/// Implementada por `AppConfig` (secure storage); os use cases dependem só desta interface, o que permite
/// testá-los sem o storage do dispositivo.
abstract interface class TemaPreferencia {
  /// Tema escolhido para o app inteiro.
  TemaApp get tema;

  /// Grava o tema escolhido; vale na hora.
  void setTema(TemaApp tema);
}
