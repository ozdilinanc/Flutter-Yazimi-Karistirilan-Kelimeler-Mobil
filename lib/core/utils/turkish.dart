/// Turkish-aware lower-casing for search. Dart's toLowerCase maps "I" to
/// "i" and "İ" to "i̇", which breaks matching for Turkish words.
/// Circumflexes are folded too, so "hala" finds "hâlâ".
String trFold(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    final c = String.fromCharCode(r);
    b.write(switch (c) {
      'I' => 'ı',
      'İ' => 'i',
      'â' || 'Â' => 'a',
      'î' || 'Î' => 'i',
      'û' || 'Û' => 'u',
      '̇' => '', // combining dot left over from other input
      _ => c.toLowerCase(),
    });
  }
  return b.toString();
}

const _alphabet = 'abcçdefgğhıijklmnoöprsştuüvwxyzq';

/// Compares two strings in Turkish alphabetical order.
int compareTr(String a, String b) {
  final x = trFold(a), y = trFold(b);
  final n = x.length < y.length ? x.length : y.length;
  for (var i = 0; i < n; i++) {
    if (x[i] == y[i]) continue;
    final ix = _alphabet.indexOf(x[i]), iy = _alphabet.indexOf(y[i]);
    if (ix == -1 || iy == -1) return x[i].compareTo(y[i]);
    return ix.compareTo(iy);
  }
  return x.length.compareTo(y.length);
}

const _vowels = 'aeıioöuüâîû';
const _backVowels = 'aıouâû';

/// A name with the dative suffix: Ece → "Ece'ye", Deniz → "Deniz'e",
/// Kaan → "Kaan'a". The apostrophe separates the suffix from a proper name.
String dativeOf(String name) {
  final n = name.trim();
  final folded = trFold(n);
  String? lastVowel;
  for (var i = folded.length - 1; i >= 0; i--) {
    if (_vowels.contains(folded[i])) {
      lastVowel = folded[i];
      break;
    }
  }
  final back = lastVowel != null && _backVowels.contains(lastVowel);
  final endsInVowel = folded.isNotEmpty && _vowels.contains(folded[folded.length - 1]);
  return "$n'${endsInVowel ? 'y' : ''}${back ? 'a' : 'e'}";
}
