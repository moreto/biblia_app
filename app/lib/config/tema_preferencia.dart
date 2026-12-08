import 'package:flutter/material.dart';

/// Tema do app (sistema, claro ou escuro), guardado entre as aberturas do app.
///
/// Implementada por `AppConfig` (secure storage); os use cases dependem só desta interface, o que permite
/// testá-los sem o storage do dispositivo.
abstract interface class TemaPreferencia {
  /// Modo atual do `MaterialApp`.
  ThemeMode get mode;

  /// Grava o modo escolhido; vale na hora.
  void setMode(ThemeMode mode);
}
