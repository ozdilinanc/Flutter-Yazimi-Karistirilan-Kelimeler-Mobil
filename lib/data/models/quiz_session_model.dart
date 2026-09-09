import 'word_model.dart';

enum QuizGameMode {
  classic, // 2 options (Doğru hangisi?)
  trueFalse, // Tek kelime (Yazımı doğru mu / yanlış mı?)
  timeAttack, // 60 saniyede en çok kelime
  mistakesReview, // Hataları tekrar etme
}

class QuizQuestion {
  final WordModel word;
  final String questionText;
  final List<String> options;
  final int correctOptionIndex;
  final bool? isWordActuallyCorrect; // Used in True/False mode

  const QuizQuestion({
    required this.word,
    required this.questionText,
    required this.options,
    required this.correctOptionIndex,
    this.isWordActuallyCorrect,
  });
}

class QuizResult {
  final QuizGameMode mode;
  final int totalQuestions;
  final int correctCount;
  final int wrongCount;
  final int score;
  final int comboMax;
  final List<WordModel> wrongWords;

  const QuizResult({
    required this.mode,
    required this.totalQuestions,
    required this.correctCount,
    required this.wrongCount,
    required this.score,
    required this.comboMax,
    required this.wrongWords,
  });

  double get accuracy =>
      totalQuestions > 0 ? (correctCount / totalQuestions) * 100 : 0.0;
}
