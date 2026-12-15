/// Keeps swear words out of the nicknames other players see. The server
/// (backend/src/index.mjs, `isOffensive`) applies the same lists and has the
/// last word; this copy only lets the app say so before anything is sent.
class NameFilter {
  NameFilter._();

  /// Short roots: blocked only as a whole word, so "Işık" (folds to "isik")
  /// stays allowed.
  static const _words = {
    'amk', 'aq', 'amq', 'oc', 'sik', 'sikik', 'got', 'ibne', 'pic', 'yarak', 'mal',
  };

  /// Long roots: blocked anywhere, even with spaces in between.
  static const _roots = [
    'orospu', 'yarrak', 'amcik', 'amina', 'sikerim', 'siktir', 'sikis', 'pezevenk',
    'kahpe', 'yavsak', 'gavat', 'kaltak', 'serefsiz', 'gotveren', 'ananiskim',
  ];

  static const _fold = {
    'ı': 'i', 'ş': 's', 'ğ': 'g', 'ü': 'u', 'ö': 'o', 'ç': 'c',
    'â': 'a', 'à': 'a', 'î': 'i', 'ì': 'i', 'û': 'u', 'ù': 'u',
    '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't',
  };

  static String _folded(String value) {
    final lower = value.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    final out = StringBuffer();
    for (final ch in lower.split('')) {
      out.write(_fold[ch] ?? ch);
    }
    return out.toString();
  }

  static bool isOffensive(String name) {
    final words = _folded(name).split(RegExp('[^a-z]+')).where((w) => w.isNotEmpty).toList();
    if (words.any(_words.contains)) return true;
    final joined = words.join();
    return _roots.any(joined.contains);
  }
}
