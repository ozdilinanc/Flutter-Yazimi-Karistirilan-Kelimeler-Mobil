class UserStatsModel {
  final int totalSolved;
  final int totalCorrect;
  final int totalWrong;
  final int highClassicScore;
  final int highTrueFalseScore;
  final int highTimeAttackScore;
  final int bestTimeAttackCorrect;
  final int maxCombo;
  final List<String> favoriteWordIds;
  final Map<String, int> mistakeCounts; // wordId -> count

  // Streak details for the visual progress bar
  final int currentStreakDays;
  final int bestStreakDays;
  final String? lastActiveDate; // YYYY-MM-DD
  final List<bool> weeklyActiveDays; // legacy, unused by the UI
  final List<String> activeDates; // YYYY-MM-DD, most recent last (≤ 90)

  const UserStatsModel({
    this.totalSolved = 0,
    this.totalCorrect = 0,
    this.totalWrong = 0,
    this.highClassicScore = 0,
    this.highTrueFalseScore = 0,
    this.highTimeAttackScore = 0,
    this.bestTimeAttackCorrect = 0,
    this.maxCombo = 0,
    this.favoriteWordIds = const [],
    this.mistakeCounts = const {},
    this.currentStreakDays = 0,
    this.bestStreakDays = 0,
    this.lastActiveDate,
    this.weeklyActiveDays = const [false, false, false, false, false, false, false],
    this.activeDates = const [],
  });

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The streak as it stands today: it only counts if you practised today
  /// or yesterday.
  int get effectiveStreak {
    if (lastActiveDate == null) return 0;
    final now = DateTime.now();
    final today = dayKey(now);
    final yesterday = dayKey(now.subtract(const Duration(days: 1)));
    return (lastActiveDate == today || lastActiveDate == yesterday) ? currentStreakDays : 0;
  }

  bool wasActiveOn(DateTime d) => activeDates.contains(dayKey(d));

  double get overallAccuracy =>
      totalSolved > 0 ? (totalCorrect / totalSolved) * 100 : 0.0;

  UserStatsModel copyWith({
    int? totalSolved,
    int? totalCorrect,
    int? totalWrong,
    int? highClassicScore,
    int? highTrueFalseScore,
    int? highTimeAttackScore,
    int? bestTimeAttackCorrect,
    int? maxCombo,
    List<String>? favoriteWordIds,
    Map<String, int>? mistakeCounts,
    int? currentStreakDays,
    int? bestStreakDays,
    String? lastActiveDate,
    List<bool>? weeklyActiveDays,
    List<String>? activeDates,
  }) {
    return UserStatsModel(
      totalSolved: totalSolved ?? this.totalSolved,
      totalCorrect: totalCorrect ?? this.totalCorrect,
      totalWrong: totalWrong ?? this.totalWrong,
      highClassicScore: highClassicScore ?? this.highClassicScore,
      highTrueFalseScore: highTrueFalseScore ?? this.highTrueFalseScore,
      highTimeAttackScore: highTimeAttackScore ?? this.highTimeAttackScore,
      bestTimeAttackCorrect: bestTimeAttackCorrect ?? this.bestTimeAttackCorrect,
      maxCombo: maxCombo ?? this.maxCombo,
      favoriteWordIds: favoriteWordIds ?? this.favoriteWordIds,
      mistakeCounts: mistakeCounts ?? this.mistakeCounts,
      currentStreakDays: currentStreakDays ?? this.currentStreakDays,
      bestStreakDays: bestStreakDays ?? this.bestStreakDays,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      weeklyActiveDays: weeklyActiveDays ?? this.weeklyActiveDays,
      activeDates: activeDates ?? this.activeDates,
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
      bestTimeAttackCorrect: json['bestTimeAttackCorrect'] as int? ?? 0,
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
      activeDates: (json['activeDates'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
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
      'bestTimeAttackCorrect': bestTimeAttackCorrect,
      'maxCombo': maxCombo,
      'favoriteWordIds': favoriteWordIds,
      'mistakeCounts': mistakeCounts,
      'currentStreakDays': currentStreakDays,
      'bestStreakDays': bestStreakDays,
      'lastActiveDate': lastActiveDate,
      'weeklyActiveDays': weeklyActiveDays,
      'activeDates': activeDates,
    };
  }
}
