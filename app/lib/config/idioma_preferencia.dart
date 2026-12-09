import 'package:flutter/widgets.dart';

/// Idioma do app, guardado entre as aberturas do app (implementada por `AppConfig`).
abstract interface class IdiomaPreferencia {
  /// Idioma escolhido; nulo segue o do aparelho.
  Locale? get locale;

  /// Grava o idioma (nulo volta ao do aparelho); vale na hora.
  void setLocale(Locale? locale);
}

/// Idiomas oferecidos nas escolhas de idioma, com o nome no próprio idioma (não traduzido).
const kIdiomas = <({Locale locale, String nome})>[
  (locale: Locale('pt', 'BR'), nome: 'Português'),
  (locale: Locale('es', 'ES'), nome: 'Español'),
  (locale: Locale('en', 'US'), nome: 'English'),
];
