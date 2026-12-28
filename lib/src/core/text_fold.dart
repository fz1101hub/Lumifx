/// Lower case without accents, so "aurora" finds "Aurora" and "noel"
/// finds "Noël".
String foldForSearch(String text) {
  const from = 'àáâãäåāçćčèéêëēěìíîïīñńòóôõöøōùúûüūýÿžšß';
  const to = 'aaaaaaaccceeeeeeiiiiinnooooooouuuuuyyzss';
  final lower = text.toLowerCase();
  final out = StringBuffer();
  for (final rune in lower.runes) {
    final char = String.fromCharCode(rune);
    final i = from.indexOf(char);
    out.write(i < 0 ? char : to[i]);
  }
  return out.toString();
}
