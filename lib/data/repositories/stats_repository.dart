import 'dart:math';
import '../datasources/preferences_data_source.dart';
import '../models/quiz_session_model.dart';
import '../models/user_stats_model.dart';

class StatsRepository {
  final PreferencesDataSource _prefsDataSource;
  UserStatsModel? _cachedStats;

  StatsRepository({PreferencesDataSource? prefsDataSource})
      : _prefsDataSource = prefsDataSource ?? PreferencesDataSource();

  Future<UserStatsModel> getStats() async {
    _cachedStats = await _prefsDataSource.loadStats();
    return _cachedStats!;
  }

  Future<UserStatsModel> recordQuizResult(QuizResult result) async {
    final current = await getStats();

    final newTotalSolved = current.totalSolved + result.totalQuestions;
    final newTotalCorrect = current.totalCorrect + result.correctCount;
    final newTotalWrong = current.totalWrong + result.wrongCount;
    final newMaxCombo = max(current.maxCombo, result.comboMax);

    int highClassic = current.highClassicScore;
    int highTrueFalse = current.highTrueFalseScore;
    int highTimeAttack = current.highTimeAttackScore;
    int bestTimeAttackCorrect = current.bestTimeAttackCorrect;

    switch (result.mode) {
      case QuizGameMode.classic:
      case QuizGameMode.mistakesReview:
        highClassic = max(highClassic, result.score);
        break;
      case QuizGameMode.trueFalse:
        highTrueFalse = max(highTrueFalse, result.score);
        break;
      case QuizGameMode.timeAttack:
        highTimeAttack = max(highTimeAttack, result.score);
        bestTimeAttackCorrect = max(bestTimeAttackCorrect, result.correctCount);
        break;
    }

    // Update mistake counts
    final newMistakes = Map<String, int>.from(current.mistakeCounts);
    for (final wrongWord in result.wrongWords) {
      newMistakes[wrongWord.id] = (newMistakes[wrongWord.id] ?? 0) + 1;
    }

    // Streak & Weekly Active Days Calculation
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final dayIndex = (now.weekday - 1).clamp(0, 6); // 0: Mon, 6: Sun

    final newWeeklyActiveDays = List<bool>.from(current.weeklyActiveDays);
    newWeeklyActiveDays[dayIndex] = true;

    int newCurrentStreak = current.currentStreakDays;
    int newBestStreak = current.bestStreakDays;

    if (current.lastActiveDate == null) {
      newCurrentStreak = 1;
    } else if (current.lastActiveDate != todayStr) {
      final lastDate = DateTime.tryParse(current.lastActiveDate!);
      if (lastDate != null) {
        final diffDays = now.difference(lastDate).inDays;
        if (diffDays == 1) {
          newCurrentStreak += 1;
        } else if (diffDays > 1) {
          newCurrentStreak = 1;
        }
      } else {
        newCurrentStreak = 1;
      }
    }
    newBestStreak = max(newBestStreak, newCurrentStreak);

    final newActiveDates = [
      ...current.activeDates.where((d) => d != todayStr),
      todayStr,
    ];
    if (newActiveDates.length > 90) {
      newActiveDates.removeRange(0, newActiveDates.length - 90);
    }

    final updated = current.copyWith(
      totalSolved: newTotalSolved,
      totalCorrect: newTotalCorrect,
      totalWrong: newTotalWrong,
      highClassicScore: highClassic,
      highTrueFalseScore: highTrueFalse,
      highTimeAttackScore: highTimeAttack,
      bestTimeAttackCorrect: bestTimeAttackCorrect,
      maxCombo: newMaxCombo,
      mistakeCounts: newMistakes,
      currentStreakDays: newCurrentStreak,
      bestStreakDays: newBestStreak,
      lastActiveDate: todayStr,
      weeklyActiveDays: newWeeklyActiveDays,
      activeDates: newActiveDates,
    );

    await _prefsDataSource.saveStats(updated);
    _cachedStats = updated;
    return updated;
  }

  Future<bool> toggleFavorite(String wordId) async {
    final current = await getStats();
    final favorites = List<String>.from(current.favoriteWordIds);
    bool isNowFavorite;

    if (favorites.contains(wordId)) {
      favorites.remove(wordId);
      isNowFavorite = false;
    } else {
      favorites.add(wordId);
      isNowFavorite = true;
    }

    final updated = current.copyWith(favoriteWordIds: favorites);
    await _prefsDataSource.saveStats(updated);
    _cachedStats = updated;
    return isNowFavorite;
  }

  Future<bool> isFavorite(String wordId) async {
    final current = await getStats();
    return current.favoriteWordIds.contains(wordId);
  }

  Future<void> removeMistake(String wordId) async {
    final current = await getStats();
    if (current.mistakeCounts.containsKey(wordId)) {
      final newMistakes = Map<String, int>.from(current.mistakeCounts);
      newMistakes.remove(wordId);
      final updated = current.copyWith(mistakeCounts: newMistakes);
      await _prefsDataSource.saveStats(updated);
      _cachedStats = updated;
    }
  }

  Future<void> clearAllMistakes() async {
    final current = await getStats();
    final updated = current.copyWith(mistakeCounts: {});
    await _prefsDataSource.saveStats(updated);
    _cachedStats = updated;
  }
}
