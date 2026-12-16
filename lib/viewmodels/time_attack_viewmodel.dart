import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../data/models/quiz_session_model.dart';
import '../data/models/word_model.dart';
import '../data/repositories/stats_repository.dart';
import '../data/repositories/word_repository.dart';

class TimeAttackViewModel extends ChangeNotifier {
  final WordRepository wordRepository;
  final StatsRepository statsRepository;

  TimeAttackViewModel({
    required this.wordRepository,
    required this.statsRepository,
  });

  static const int initialDurationSeconds = 60;

  Timer? _timer;
  int _secondsRemaining = initialDurationSeconds;
  int get secondsRemaining => _secondsRemaining;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  bool _isGameOver = false;
  bool get isGameOver => _isGameOver;

  List<QuizQuestion> _questions = [];
  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  QuizQuestion? get currentQuestion =>
      _questions.isNotEmpty && _currentIndex < _questions.length
          ? _questions[_currentIndex]
          : null;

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

  QuizResult? _lastResult;
  QuizResult? get lastResult => _lastResult;

  int? _feedbackOptionIndex; // For momentary tap feedback
  bool? _isFeedbackCorrect;
  int? get feedbackOptionIndex => _feedbackOptionIndex;
  bool? get isFeedbackCorrect => _isFeedbackCorrect;

  int _bestCorrect = 0;
  int get bestCorrect => _bestCorrect;

  int _previousBest = 0;
  int get previousBest => _previousBest;

  bool get isNewRecord => _correctCount > 0 && _correctCount > _previousBest;

  Future<void> loadBest() async {
    final stats = await statsRepository.getStats();
    _bestCorrect = stats.bestTimeAttackCorrect;
    notifyListeners();
  }

  Future<void> startGame() async {
    _timer?.cancel();
    _secondsRemaining = initialDurationSeconds;
    _isPlaying = true;
    _isGameOver = false;
    _score = 0;
    _combo = 0;
    _maxCombo = 0;
    _correctCount = 0;
    _wrongCount = 0;
    _wrongWords.clear();
    _currentIndex = 0;
    _lastResult = null;
    _feedbackOptionIndex = null;
    _isFeedbackCorrect = null;
    notifyListeners();

    final stats = await statsRepository.getStats();
    _bestCorrect = stats.bestTimeAttackCorrect;
    _previousBest = stats.bestTimeAttackCorrect;

    // Generate large batch of questions for rapid play
    _questions = await wordRepository.generateClassicQuestions(count: 150);

    _startTimer();
    notifyListeners();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        _secondsRemaining--;
        notifyListeners();
      } else {
        finishGame();
      }
    });
  }

  void answer(int selectedIndex) {
    if (!_isPlaying || _isGameOver || currentQuestion == null || _feedbackOptionIndex != null) {
      return;
    }

    final isCorrect = selectedIndex == currentQuestion!.correctOptionIndex;
    _feedbackOptionIndex = selectedIndex;
    _isFeedbackCorrect = isCorrect;

    if (isCorrect) {
      _correctCount++;
      _combo++;
      if (_combo > _maxCombo) _maxCombo = _combo;
      _score += 15 * _combo;
      // Bonus: +1 second every 3 combos
      if (_combo % 3 == 0) {
        _secondsRemaining += 1;
      }
    } else {
      _wrongCount++;
      _combo = 0;
      _wrongWords.add(currentQuestion!.word);
      // Penalty: -2 seconds for wrong answer
      _secondsRemaining = (_secondsRemaining - 2).clamp(0, 999);
    }

    notifyListeners();

    // Advance quickly
    Future.delayed(const Duration(milliseconds: 250), () {
      if (!_isPlaying || _isGameOver) return;
      _feedbackOptionIndex = null;
      _isFeedbackCorrect = null;

      if (_currentIndex + 1 < _questions.length) {
        _currentIndex++;
      } else {
        // Pool exhausted, end game
        finishGame();
        return;
      }
      notifyListeners();
    });
  }

  Future<void> finishGame() async {
    _timer?.cancel();
    _isPlaying = false;
    _isGameOver = true;

    _lastResult = QuizResult(
      mode: QuizGameMode.timeAttack,
      totalQuestions: _correctCount + _wrongCount,
      correctCount: _correctCount,
      wrongCount: _wrongCount,
      score: _score,
      comboMax: _maxCombo,
      wrongWords: List.from(_wrongWords),
    );

    await statsRepository.recordQuizResult(_lastResult!);
    _bestCorrect = max(_bestCorrect, _correctCount);
    notifyListeners();
  }

  /// Leaves the game early: stops the clock, records nothing, shows no result.
  void abandonGame({bool notify = true}) {
    _timer?.cancel();
    _isPlaying = false;
    _isGameOver = false;
    _lastResult = null;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
