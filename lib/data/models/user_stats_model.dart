class UserStatsModel {
  final int totalSolved;
  final int totalCorrect;
  final int totalWrong;
  final int highClassicScore;
  final int highTrueFalseScore;
  final int highTimeAttackScore;
  final int maxCombo;
  final List<String> favoriteWordIds;
  final Map<String, int> mistakeCounts; // wordId -> count

  // Streak details for the visual progress bar
  final int currentStreakDays;
  final int bestStreakDays;
  final String? lastActiveDate; // YYYY-MM-DD
  final List<bool> weeklyActiveDays; // 7 days (Pzt, Sal, Çar, Per, Cum, Cmt, Paz)

  const UserStatsModel({
    this.totalSolved = 0,
    this.totalCorrect = 0,
    this.totalWrong = 0,
    this.highClassicScore = 0,
    this.highTrueFalseScore = 0,
    this.highTimeAttackScore = 0,
    this.maxCombo = 0,
    this.favoriteWordIds = const [],
    this.mistakeCounts = const {},
    this.currentStreakDays = 0,
    this.bestStreakDays = 0,
    this.lastActiveDate,
    this.weeklyActiveDays = const [false, false, false, false, false, false, false],
  });

  double get overallAccuracy =>
      totalSolved > 0 ? (totalCorrect / totalSolved) * 100 : 0.0;

  UserStatsModel copyWith({
    int? totalSolved,
    int? totalCorrect,
    int? totalWrong,
    int? highClassicScore,
    int? highTrueFalseScore,
    int? highTimeAttackScore,
    int? maxCombo,
    List<String>? favoriteWordIds,
    Map<String, int>? mistakeCounts,
    int? currentStreakDays,
    int? bestStreakDays,
    String? lastActiveDate,
    List<bool>? weeklyActiveDays,
  }) {
    return UserStatsModel(
      totalSolved: totalSolved ?? this.totalSolved,
      totalCorrect: totalCorrect ?? this.totalCorrect,
      totalWrong: totalWrong ?? this.totalWrong,
      highClassicScore: highClassicScore ?? this.highClassicScore,
      highTrueFalseScore: highTrueFalseScore ?? this.highTrueFalseScore,
      highTimeAttackScore: highTimeAttackScore ?? this.highTimeAttackScore,
      maxCombo: maxCombo ?? this.maxCombo,
      favoriteWordIds: favoriteWordIds ?? this.favoriteWordIds,
      mistakeCounts: mistakeCounts ?? this.mistakeCounts,
      currentStreakDays: currentStreakDays ?? this.currentStreakDays,
      bestStreakDays: bestStreakDays ?? this.bestStreakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      weeklyActiveDays: weeklyActiveDays ?? this.weeklyActiveDays,
    );
  }

  factory UserStatsModel.fromJson(Map<String, dynamic> json) {
    return UserStatsModel(
      totalSolved: json['totalSolved'] as int? ?? 0,
      totalCorrect: json['totalCorrect'] as int? ?? 0,
      totalWrong: json['totalWrong'] as int? ?? 0,
      highClassicScore: json['highClassicScore'] as int? ?? 0,
      highTrueFalseScore: json['highTrueFalseScore'] as int? ?? 0,
      highTimeAttackScore: json['highTimeAttackScore'] as int? ?? 0,
      maxCombo: json['maxCombo'] as int? ?? 0,
      favoriteWordIds: (json['favoriteWordIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      mistakeCounts: (json['mistakeCounts'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v as int)) ??
          {},
      currentStreakDays: json['currentStreakDays'] as int? ?? 0,
      bestStreakDays: json['bestStreakDays'] as int? ?? 0,
      lastActiveDate: json['lastActiveDate'] as String?,
      weeklyActiveDays: (json['weeklyActiveDays'] as List<dynamic>?)
              ?.map((e) => e as bool)
              .toList() ??
          const [false, false, false, false, false, false, false],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalSolved': totalSolved,
      'totalCorrect': totalCorrect,
      'totalWrong': totalWrong,
      'highClassicScore': highClassicScore,
      'highTrueFalseScore': highTrueFalseScore,
      'highTimeAttackScore': highTimeAttackScore,
      'maxCombo': maxCombo,
      'favoriteWordIds': favoriteWordIds,
      'mistakeCounts': mistakeCounts,
      'currentStreakDays': currentStreakDays,
      'bestStreakDays': bestStreakDays,
      'lastActiveDate': lastActiveDate,
      'weeklyActiveDays': weeklyActiveDays,
    };
  }
}
