import 'word_model.dart';

enum OnlineMatchStatus {
  idle,
  searching,
  matched,
  roundActive,
  roundFinished,
  matchFinished,
  opponentDisconnected,
}

class OnlinePlayer {
  final String id;
  final String displayName;
  final String? avatarUrl;
  final int score;
  final int currentStreak;
  final bool hasAnsweredCurrentRound;

  const OnlinePlayer({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.score = 0,
    this.currentStreak = 0,
    this.hasAnsweredCurrentRound = false,
  });

  OnlinePlayer copyWith({
    String? id,
    String? displayName,
    String? avatarUrl,
    int? score,
    int? currentStreak,
    bool? hasAnsweredCurrentRound,
  }) {
    return OnlinePlayer(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      score: score ?? this.score,
      currentStreak: currentStreak ?? this.currentStreak,
      hasAnsweredCurrentRound:
          hasAnsweredCurrentRound ?? this.hasAnsweredCurrentRound,
    );
  }

  factory OnlinePlayer.fromJson(Map<String, dynamic> json) {
    return OnlinePlayer(
      id: json['id'] as String,
      displayName: json['displayName'] as String? ?? 'Oyuncu',
      avatarUrl: json['avatarUrl'] as String?,
      score: json['score'] as int? ?? 0,
      currentStreak: json['currentStreak'] as int? ?? 0,
      hasAnsweredCurrentRound: json['hasAnsweredCurrentRound'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'score': score,
      'currentStreak': currentStreak,
      'hasAnsweredCurrentRound': hasAnsweredCurrentRound,
    };
  }
}

class OnlineRound {
  final int roundIndex;
  final int totalRounds;
  final WordModel word;
  final List<String> options;
  final int correctOptionIndex;
  final int timeLimitSeconds;

  const OnlineRound({
    required this.roundIndex,
    required this.totalRounds,
    required this.word,
    required this.options,
    required this.correctOptionIndex,
    this.timeLimitSeconds = 10,
  });
}

class OnlineMatchSession {
  final String matchId;
  final OnlinePlayer me;
  final OnlinePlayer opponent;
  final List<OnlineRound> rounds;
  final int currentRoundIndex;
  final OnlineMatchStatus status;

  const OnlineMatchSession({
    required this.matchId,
    required this.me,
    required this.opponent,
    required this.rounds,
    this.currentRoundIndex = 0,
    this.status = OnlineMatchStatus.matched,
  });

  OnlineRound? get currentRound =>
      currentRoundIndex < rounds.length ? rounds[currentRoundIndex] : null;

  bool get isFinalRound => currentRoundIndex == rounds.length - 1;
}
