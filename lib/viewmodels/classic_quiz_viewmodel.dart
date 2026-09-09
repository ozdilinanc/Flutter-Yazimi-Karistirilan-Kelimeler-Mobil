import 'package:flutter/foundation.dart';
import '../data/models/quiz_session_model.dart';
import '../data/models/word_model.dart';
import '../data/repositories/stats_repository.dart';
import '../data/repositories/word_repository.dart';

class ClassicQuizViewModel extends ChangeNotifier {
  final WordRepository wordRepository;
  final StatsRepository statsRepository;

  ClassicQuizViewModel({
    required this.wordRepository,
    required this.statsRepository,
  });

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<QuizQuestion> _questions = [];
  List<QuizQuestion> get questions => _questions;

  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  int? _selectedOptionIndex;
  int? get selectedOptionIndex => _selectedOptionIndex;

  bool _isAnswerSubmitted = false;
  bool get isAnswerSubmitted => _isAnswerSubmitted;

  int _score = 0;
  int get score => _score;

  int _combo = 0;
  int get combo => _combo;

  int _maxCombo = 0;
  int get maxCombo => _maxCombo;

  int _correctCount = 0;
  int get correctCount => _correctCount;

  int _wrongCount = 0;
  int get wrongCount => _wrongCount;

  final List<WordModel> _wrongWords = [];
  List<WordModel> get wrongWords => _wrongWords;

  bool _isQuizFinished = false;
  bool get isQuizFinished => _isQuizFinished;

  QuizResult? _lastResult;
  QuizResult? get lastResult => _lastResult;

  QuizQuestion? get currentQuestion =>
      _questions.isNotEmpty && _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

  double get progress =>
      _questions.isNotEmpty ? (_currentIndex + 1) / _questions.length : 0.0;

  Future<void> startQuiz({
    int questionCount = 10,
    List<String>? specificWordIds,
    QuizGameMode mode = QuizGameMode.classic,
  }) async {
    _isLoading = true;
    _currentIndex = 0;
    _selectedOptionIndex = null;
    _isAnswerSubmitted = false;
    _score = 0;
    _combo = 0;
    _maxCombo = 0;
    _correctCount = 0;
    _wrongCount = 0;
    _wrongWords.clear();
    _isQuizFinished = false;
    _lastResult = null;
    notifyListeners();

    _questions = await wordRepository.generateClassicQuestions(
      count: questionCount,
      specificWordIds: specificWordIds,
    );

    _isLoading = false;
    notifyListeners();
  }

  void selectOption(int index) {
    if (_isAnswerSubmitted || currentQuestion == null) return;

    _selectedOptionIndex = index;
    _isAnswerSubmitted = true;

    final isCorrect = index == currentQuestion!.correctOptionIndex;

    if (isCorrect) {
      _correctCount++;
      _combo++;
      if (_combo > _maxCombo) _maxCombo = _combo;
      _score += 10 * _combo;
    } else {
      _wrongCount++;
      _combo = 0;
      _wrongWords.add(currentQuestion!.word);
    }

    notifyListeners();
  }

  Future<void> nextQuestion({QuizGameMode mode = QuizGameMode.classic}) async {
    if (_currentIndex + 1 < _questions.length) {
      _currentIndex++;
      _selectedOptionIndex = null;
      _isAnswerSubmitted = false;
      notifyListeners();
    } else {
      _isQuizFinished = true;
      _lastResult = QuizResult(
        mode: mode,
        totalQuestions: _questions.length,
        correctCount: _correctCount,
        wrongCount: _wrongCount,
        score: _score,
        comboMax: _maxCombo,
        wrongWords: List.from(_wrongWords),
      );

      // Save to stats repository
      await statsRepository.recordQuizResult(_lastResult!);
      notifyListeners();
    }
  }
}
