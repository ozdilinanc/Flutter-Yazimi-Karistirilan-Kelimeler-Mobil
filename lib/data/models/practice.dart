import 'word_model.dart';

enum QuestionKind {
  /// Two spellings, pick the right one.
  choice,

  /// Four spellings (three right, one wrong), pick the misspelled one.
  findWrong,

  /// One spelling shown, judge it right or wrong.
  judge,

  /// A full sentence for a rule, judge it right or wrong.
  sentence,
}

class PracticeQuestion {
  final QuestionKind kind;

  /// choice: the two spellings. judge/sentence: the shown text.
  final List<String> options;
  final String? shown;

  /// choice: index of the correct option. judge/sentence: 0 = Doğru, 1 = Yanlış.
  final int correctIndex;

  final WordModel? word;

  /// sentence: the corrected sentence when the shown one is wrong.
  final String? correction;
  final String? explanation;

  const PracticeQuestion({
    required this.kind,
    required this.correctIndex,
    this.options = const [],
    this.shown,
    this.word,
    this.correction,
    this.explanation,
  });

  String get prompt => switch (kind) {
        QuestionKind.choice => 'Hangisi doğru yazılmış?',
        QuestionKind.findWrong => 'Hangisinin yazımı yanlış?',
        QuestionKind.judge => 'Bu yazım doğru mu?',
        QuestionKind.sentence => 'Bu cümlenin yazımı doğru mu?',
      };
}

enum SessionKind { lesson, daily, review, quickChoice, quickFindWrong, quickJudge, duel }

class SessionOutcome {
  final SessionKind kind;
  final int total;
  final int correct;
  final List<WordModel> missedWords;
  /// Sentence questions answered wrong, as the correct sentence.
  final List<String> missedSentences;
  final bool passed; // lesson only
  final String? lessonId;

  const SessionOutcome({
    required this.kind,
    required this.total,
    required this.correct,
    required this.missedWords,
    required this.missedSentences,
    required this.passed,
    this.lessonId,
  });

  double get accuracy => total == 0 ? 0 : correct / total;
}
