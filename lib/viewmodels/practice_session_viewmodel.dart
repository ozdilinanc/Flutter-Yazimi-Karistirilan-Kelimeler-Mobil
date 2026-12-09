import 'package:flutter/foundation.dart';
import '../data/models/practice.dart';
import '../data/models/quiz_session_model.dart';
import '../data/models/word_model.dart';
import '../data/repositories/curriculum_repository.dart';
import '../data/repositories/stats_repository.dart';

/// One run through a list of questions. Created per screen, never shared,
/// so leaving a session can never leak state into the next one.
class PracticeSessionViewModel extends ChangeNotifier {
  final SessionKind kind;
  final List<PracticeQuestion> questions;
  final StatsRepository stats;
  final CurriculumRepository curriculum;
  final String? lessonId;

  /// A lesson counts as done at this accuracy or above.
  static const double passMark = 0.75;

  PracticeSessionViewModel({
    required this.kind,
    required this.questions,
    required this.stats,
    required this.curriculum,
    this.lessonId,
  });

  int _index = 0;
  int? _selected;
  int _correct = 0;
  final List<WordModel> _missedWords = [];
  final Set<String> _correctWordIds = {};
  final List<String> _missedSentences = [];
  SessionOutcome? _outcome;
  bool _saving = false;

  int get index => _index;
  int get total => questions.length;
  PracticeQuestion get current => questions[_index];
  int? get selected => _selected;
  bool get answered => _selected != null;
  bool get isLast => _index == questions.length - 1;
  SessionOutcome? get outcome => _outcome;

  /// Fraction of questions already answered (moves when you answer).
  double get progress =>
      total == 0 ? 0 : (_index + (answered ? 1 : 0)) / total;

  bool get lastAnswerCorrect => _selected == current.correctIndex;

  void answer(int option) {
    if (answered) return;
    _selected = option;
    final q = current;
    if (option == q.correctIndex) {
      _correct++;
      if (q.word != null) _correctWordIds.add(q.word!.id);
    } else if (q.word != null) {
      if (!_missedWords.contains(q.word)) _missedWords.add(q.word!);
    } else {
      final right = q.correctIndex == 0 ? q.shown : q.correction;
      if (right != null) _missedSentences.add(right);
    }
    notifyListeners();
  }

  Future<void> next() async {
    if (!answered || _saving) return;
    if (!isLast) {
      _index++;
      _selected = null;
      notifyListeners();
      return;
    }
    _saving = true;
    await _finish();
    _saving = false;
    notifyListeners();
  }

  Future<void> _finish() async {
    final accuracy = total == 0 ? 0.0 : _correct / total;
    final passed = kind != SessionKind.lesson || accuracy >= passMark;

    // Stats + mistake list. A word you got wrong here goes on the list.
    await stats.recordQuizResult(QuizResult(
      mode: switch (kind) {
        SessionKind.quickJudge => QuizGameMode.trueFalse,
        SessionKind.review => QuizGameMode.mistakesReview,
        _ => QuizGameMode.classic,
      },
      totalQuestions: total,
      correctCount: _correct,
      wrongCount: total - _correct,
      score: _correct,
      comboMax: 0,
      wrongWords: _missedWords,
    ));

    // A word answered correctly (and never missed) in this session leaves
    // the mistake list.
    final current = await stats.getStats();
    for (final id in _correctWordIds) {
      final missedNow = _missedWords.any((w) => w.id == id);
      if (!missedNow && current.mistakeCounts.containsKey(id)) {
        await stats.removeMistake(id);
      }
    }

    if (kind == SessionKind.lesson && passed && lessonId != null) {
      await curriculum.markLessonDone(lessonId!, accuracy);
    }

    _outcome = SessionOutcome(
      kind: kind,
      total: total,
      correct: _correct,
      missedWords: List.unmodifiable(_missedWords),
      missedSentences: List.unmodifiable(_missedSentences),
      passed: passed,
      lessonId: lessonId,
    );
  }
}
