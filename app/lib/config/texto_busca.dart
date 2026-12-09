/// [texto] em minúsculas e sem acentos, para comparar buscas ("Fé" acha "fe" e vice-versa).
///
/// Troca cada unidade do texto por uma só, então as posições do resultado valem no texto original (para destacar
/// o trecho encontrado).
String semAcento(String texto) {
  const de = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
  const para = 'aaaaaeeeeiiiiooooouuuucn';
  final buffer = StringBuffer();
  for (final unidade in texto.split('')) {
    final minuscula = unidade.toLowerCase();
    final c = minuscula.length == 1 ? minuscula : unidade;
    final i = de.indexOf(c);
    buffer.write(i < 0 ? c : para[i]);
  }
  return buffer.toString();
}
