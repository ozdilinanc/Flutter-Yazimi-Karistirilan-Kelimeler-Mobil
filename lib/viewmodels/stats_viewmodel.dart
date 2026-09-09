import 'package:flutter/foundation.dart';
import '../data/models/user_stats_model.dart';
import '../data/models/word_model.dart';
import '../data/repositories/stats_repository.dart';
import '../data/repositories/word_repository.dart';

class AchievementItem {
  final String title;
  final String description;
  final String icon;
  final bool isUnlocked;
  final double progress; // 0.0 to 1.0

  const AchievementItem({
    required this.title,
    required this.description,
    required this.icon,
    required this.isUnlocked,
    required this.progress,
  });
}

class MistakeWordEntry {
  final WordModel word;
  final int count;

  const MistakeWordEntry({
    required this.word,
    required this.count,
  });
}

class StatsViewModel extends ChangeNotifier {
  final StatsRepository statsRepository;
  final WordRepository wordRepository;

  StatsViewModel({
    required this.statsRepository,
    required this.wordRepository,
  });

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  UserStatsModel _stats = const UserStatsModel();
  UserStatsModel get stats => _stats;

  List<MistakeWordEntry> _mistakeWords = [];
  List<MistakeWordEntry> get mistakeWords => _mistakeWords;

  List<AchievementItem> _achievements = [];
  List<AchievementItem> get achievements => _achievements;

  Future<void> loadStats() async {
    _isLoading = true;
    notifyListeners();

    _stats = await statsRepository.getStats();
    await _loadMistakeEntries();
    _computeAchievements();

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadMistakeEntries() async {
    final entries = <MistakeWordEntry>[];
    for (final entry in _stats.mistakeCounts.entries) {
      final word = await wordRepository.getWordById(entry.key);
      if (word != null) {
        entries.add(MistakeWordEntry(word: word, count: entry.value));
      }
    }
    // Sort descending by mistake count
    entries.sort((a, b) => b.count.compareTo(a.count));
    _mistakeWords = entries;
  }

  void _computeAchievements() {
    final solved = _stats.totalSolved;
    final maxCombo = _stats.maxCombo;
    final accuracy = _stats.overallAccuracy;

    _achievements = [
      AchievementItem(
        title: 'İlk Adım',
        description: 'İlk kelime testini tamamla',
        icon: '🎯',
        isUnlocked: solved >= 10,
        progress: (solved / 10).clamp(0.0, 1.0),
      ),
      AchievementItem(
        title: 'Kelime Çırağı',
        description: '50 kelimeyi geride bırak',
        icon: '📖',
        isUnlocked: solved >= 50,
        progress: (solved / 50).clamp(0.0, 1.0),
      ),
      AchievementItem(
        title: 'Yazım Ustası',
        description: '100 kelimeyi tamamla',
        icon: '🏆',
        isUnlocked: solved >= 100,
        progress: (solved / 100).clamp(0.0, 1.0),
      ),
      AchievementItem(
        title: 'Ateşli Seri',
        description: 'Tek oyunda 10 kombo serisi yakala',
        icon: '🔥',
        isUnlocked: maxCombo >= 10,
        progress: (maxCombo / 10).clamp(0.0, 1.0),
      ),
      AchievementItem(
        title: 'Keskin Göz',
        description: '%85 ve üzeri başarı oranına ulaş',
        icon: '👁️',
        isUnlocked: solved >= 20 && accuracy >= 85,
        progress: solved >= 20 ? (accuracy / 85).clamp(0.0, 1.0) : 0.0,
      ),
    ];
  }

  Future<void> removeMistake(String wordId) async {
    await statsRepository.removeMistake(wordId);
    await loadStats();
  }

  Future<void> clearAllMistakes() async {
    await statsRepository.clearAllMistakes();
    await loadStats();
  }
}
