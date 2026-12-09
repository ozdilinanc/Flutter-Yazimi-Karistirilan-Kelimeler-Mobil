import 'practice.dart';
import 'word_model.dart';

/// One answer in a race: which option, and how long it took. [choice] is
/// [DuelAnswer.timedOut] when the ten seconds ran out.
class DuelAnswer {
  static const timedOut = -1;

  final int choice;
  final int ms;
  const DuelAnswer(this.choice, this.ms);

  bool get isTimeout => choice == timedOut;

  List<int> toJson() => [choice, ms];
  factory DuelAnswer.fromJson(List json) => DuelAnswer(json[0] as int, json[1] as int);
}

/// Points for one question: nothing when wrong or late, 100 for a right
/// answer plus up to 100 more the faster it came.
class DuelScoring {
  DuelScoring._();

  static const questionMs = 10000;
  static const base = 100;
  static const speedBonus = 100;
  static const maxPerQuestion = base + speedBonus;

  static int points({required bool correct, required int ms}) {
    if (!correct) return 0;
    final left = (questionMs - ms).clamp(0, questionMs);
    return base + left * speedBonus ~/ questionMs;
  }
}

/// One player's finished run through a friend quiz.
class DuelPlayer {
  final String name;
  final int correct;
  final int total;
  final Duration time;
  final int points;

  /// Every answer in order, so a later player can race this one. Empty when
  /// the run is not known question by question.
  final List<DuelAnswer> answers;

  const DuelPlayer({
    required this.name,
    required this.correct,
    required this.total,
    required this.time,
    required this.points,
    this.answers = const [],
  });

  /// Scores [answers] against [questions].
  factory DuelPlayer.fromRun(String name, DuelRun run) {
    var correct = 0;
    var points = 0;
    var ms = 0;
    for (var i = 0; i < run.answers.length; i++) {
      final a = run.answers[i];
      final ok = a.choice == run.questions[i].correctIndex;
      if (ok) correct++;
      points += DuelScoring.points(correct: ok, ms: a.ms);
      ms += a.ms;
    }
    return DuelPlayer(
      name: name,
      correct: correct,
      total: run.questions.length,
      time: Duration(milliseconds: ms),
      points: points,
      answers: run.answers,
    );
  }

  /// What this player scored on question [i], or null if it is not known.
  int? pointsAt(int i, List<PracticeQuestion> questions) {
    if (i >= answers.length) return null;
    final a = answers[i];
    return DuelScoring.points(correct: a.choice == questions[i].correctIndex, ms: a.ms);
  }
}

/// A finished race on this phone: the questions and my answers to them.
class DuelRun {
  final List<PracticeQuestion> questions;
  final List<DuelAnswer> answers;
  final List<WordModel> missedWords;

  const DuelRun({
    required this.questions,
    required this.answers,
    required this.missedWords,
  });
}

enum DuelVerdict { won, lost, draw }

extension DuelPlayerCompare on DuelPlayer {
  /// More points wins; a gap under 25 points counts as a draw.
  DuelVerdict against(DuelPlayer other) {
    final gap = points - other.points;
    if (gap.abs() < 25) return DuelVerdict.draw;
    return gap > 0 ? DuelVerdict.won : DuelVerdict.lost;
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

/// Who is in a room before the race, and when it starts.
class DuelLobby {
  final List<String> players;
  final bool isHost;

  /// Time left until the host's start, or null while nobody has started.
  /// Zero or negative means the race is already under way.
  final Duration? startIn;

  /// Code of the rematch room somebody opened from this room, if any.
  final String? next;

  const DuelLobby({
    required this.players,
    required this.isHost,
    this.startIn,
    this.next,
  });

  factory DuelLobby.fromJson(Map<String, dynamic> json) {
    final startIn = json['start_in'] as int?;
    return DuelLobby(
      players: [for (final n in json['players'] as List) n as String],
      isHost: json['host'] == true,
      startIn: startIn == null ? null : Duration(milliseconds: startIn),
      next: json['next'] as String?,
    );
  }
}
