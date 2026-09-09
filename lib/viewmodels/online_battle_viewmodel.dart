import 'dart:async';
import 'package:flutter/foundation.dart';
import '../data/models/online_game_model.dart';
import '../data/repositories/online_battle_repository.dart';

class OnlineBattleViewModel extends ChangeNotifier {
  final OnlineBattleRepository repository;

  OnlineBattleViewModel({required this.repository});

  OnlineMatchStatus _status = OnlineMatchStatus.idle;
  OnlineMatchStatus get status => _status;

  OnlineMatchSession? _session;
  OnlineMatchSession? get session => _session;

  Timer? _roundTimer;
  int _secondsLeft = 8;
  int get secondsLeft => _secondsLeft;

  int? _mySelectedOption;
  int? get mySelectedOption => _mySelectedOption;

  bool? _isMyAnswerCorrect;
  bool? get isMyAnswerCorrect => _isMyAnswerCorrect;

  int _myScore = 0;
  int get myScore => _myScore;

  int _opponentScore = 0;
  int get opponentScore => _opponentScore;

  Future<void> startMatchmaking({String playerName = 'Ben'}) async {
    _status = OnlineMatchStatus.searching;
    _myScore = 0;
    _opponentScore = 0;
    _mySelectedOption = null;
    _isMyAnswerCorrect = null;
    notifyListeners();

    _session = await repository.findMatch(playerName: playerName);
    _status = OnlineMatchStatus.matched;
    notifyListeners();

    // After 1.5 seconds start first round
    Future.delayed(const Duration(milliseconds: 1500), () {
      _startCurrentRound();
    });
  }

  void _startCurrentRound() {
    if (_session == null) return;
    _status = OnlineMatchStatus.roundActive;
    _secondsLeft = _session!.currentRound?.timeLimitSeconds ?? 8;
    _mySelectedOption = null;
    _isMyAnswerCorrect = null;
    notifyListeners();

    _roundTimer?.cancel();
    _roundTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft > 0) {
        _secondsLeft--;
        notifyListeners();
      } else {
        _endRound();
      }
    });
  }

  void submitAnswer(int optionIndex) {
    if (_status != OnlineMatchStatus.roundActive || _mySelectedOption != null) {
      return;
    }

    _mySelectedOption = optionIndex;
    final currentRound = _session?.currentRound;
    if (currentRound == null) return;

    final isCorrect = optionIndex == currentRound.correctOptionIndex;
    _isMyAnswerCorrect = isCorrect;

    if (isCorrect) {
      _myScore += 20 + (_secondsLeft * 2); // speed bonus
    }

    notifyListeners();

    // Simulated opponent answer
    Future.delayed(const Duration(milliseconds: 600), () {
      _opponentScore += 25; // opponent gets some score
      _endRound();
    });
  }

  void _endRound() {
    _roundTimer?.cancel();
    _status = OnlineMatchStatus.roundFinished;
    notifyListeners();

    Future.delayed(const Duration(seconds: 2), () {
      if (_session != null && !_session!.isFinalRound) {
        _session = OnlineMatchSession(
          matchId: _session!.matchId,
          me: _session!.me.copyWith(score: _myScore),
          opponent: _session!.opponent.copyWith(score: _opponentScore),
          rounds: _session!.rounds,
          currentRoundIndex: _session!.currentRoundIndex + 1,
          status: OnlineMatchStatus.roundActive,
        );
        _startCurrentRound();
      } else {
        _status = OnlineMatchStatus.matchFinished;
        notifyListeners();
      }
    });
  }

  void reset() {
    _roundTimer?.cancel();
    _status = OnlineMatchStatus.idle;
    _session = null;
    _myScore = 0;
    _opponentScore = 0;
    _mySelectedOption = null;
    _isMyAnswerCorrect = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _roundTimer?.cancel();
    super.dispose();
  }
}
