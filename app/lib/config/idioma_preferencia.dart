import 'dart:ui' show PlatformDispatcher;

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

/// Bandeira do país do [locale] (emoji a partir das duas letras do `countryCode`, ex.: `BR` → 🇧🇷); vazia sem país
/// ou com região numérica.
String bandeiraIdioma(Locale locale) {
  final pais = locale.countryCode;
  if (pais == null || !RegExp(r'^[A-Z]{2}$').hasMatch(pais)) return '';
  return String.fromCharCodes(pais.codeUnits.map((c) => 0x1F1E6 + c - 0x41));
}

/// Código ISO 639-1 do idioma em que o app está (`pt`, `es` ou `en`), o mesmo que o `MaterialApp` resolve: o
/// escolhido ou, sem escolha, o primeiro idioma do aparelho entre os de [kIdiomas]; senão o primeiro deles.
String idiomaDoApp(Locale? escolhido, [List<Locale>? doAparelho]) {
  final suportados = {for (final i in kIdiomas) i.locale.languageCode};
  final candidatos = escolhido != null ? [escolhido] : (doAparelho ?? PlatformDispatcher.instance.locales);
  for (final locale in candidatos) {
    if (suportados.contains(locale.languageCode)) return locale.languageCode;
  }
  return kIdiomas.first.locale.languageCode;
}
