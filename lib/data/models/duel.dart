/// One player's finished run through a friend quiz.
class DuelPlayer {
  final String name;
  final int correct;
  final int total;
  final Duration time;

  const DuelPlayer({
    required this.name,
    required this.correct,
    required this.total,
    required this.time,
  });
}

enum DuelVerdict { won, lost, draw }

extension DuelPlayerCompare on DuelPlayer {
  /// More correct answers wins; equal answers go to the faster player,
  /// and a gap under two seconds counts as a draw.
  DuelVerdict against(DuelPlayer other) {
    if (correct != other.correct) {
      return correct > other.correct ? DuelVerdict.won : DuelVerdict.lost;
    }
    final gap = (time - other.time).inMilliseconds;
    if (gap.abs() < 2000) return DuelVerdict.draw;
    return gap < 0 ? DuelVerdict.won : DuelVerdict.lost;
  }
}

/// Room codes: six characters from an alphabet without look-alikes. The code
/// is also the seed, so the same code gives the same questions on any phone.
class DuelCode {
  DuelCode._();

  static const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  static const length = 6;

  static String generate(int randomValue) {
    var n = randomValue & 0x3FFFFFFF; // 30 bits
    final chars = <String>[];
    for (var i = 0; i < length; i++) {
      chars.add(_alphabet[n & 31]);
      n >>= 5;
    }
    return chars.join();
  }

  /// Uppercases and fixes common typos (O→0 isn't in the alphabet, so just
  /// reject anything else). Returns null if the code is not valid.
  static String? normalize(String input) {
    final s = input.trim().toUpperCase().replaceAll(RegExp(r'\s'), '');
    if (s.length != length) return null;
    for (final c in s.split('')) {
      if (!_alphabet.contains(c)) return null;
    }
    return s;
  }

  static int seedOf(String code) {
    var n = 0;
    for (final c in code.split('')) {
      n = (n << 5) | _alphabet.indexOf(c);
    }
    return n;
  }
}
