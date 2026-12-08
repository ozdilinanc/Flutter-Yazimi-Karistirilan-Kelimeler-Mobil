import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/curriculum.dart';
import '../models/user_stats_model.dart';

class PreferencesDataSource {
  static const String _keyStats = 'user_stats_v1';
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keySoundEnabled = 'sound_effects_enabled';
  static const String _keyPath = 'path_progress_v1';
  static const String _keyThemeChoice = 'theme_choice_v2'; // system|light|dark

  Future<UserStatsModel> loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_keyStats);

    if (jsonString != null && jsonString.isNotEmpty) {
      try {
        final Map<String, dynamic> decoded =
            json.decode(jsonString) as Map<String, dynamic>;
        return UserStatsModel.fromJson(decoded);
      } catch (_) {
        return const UserStatsModel();
      }
    }
    return const UserStatsModel();
  }

  Future<void> saveStats(UserStatsModel stats) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = json.encode(stats.toJson());
    await prefs.setString(_keyStats, jsonString);
  }

  Future<bool> getIsDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyThemeMode) ?? false;
  }

  Future<void> setIsDarkMode(bool isDark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyThemeMode, isDark);
  }

  Future<bool> getSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keySoundEnabled) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySoundEnabled, enabled);
  }

  Future<PathProgress> loadPathProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyPath);
    if (raw == null || raw.isEmpty) return const PathProgress();
    try {
      return PathProgress.fromJson(json.decode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const PathProgress();
    }
  }

  Future<void> savePathProgress(PathProgress progress) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPath, json.encode(progress.toJson()));
  }

  /// 'system', 'light' or 'dark'. Migrates the old boolean setting.
  Future<String> getThemeChoice() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_keyThemeChoice);
    if (v != null) return v;
    final legacy = prefs.getBool(_keyThemeMode);
    if (legacy == null) return 'system';
    return legacy ? 'dark' : 'light';
  }

  Future<void> setThemeChoice(String choice) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeChoice, choice);
  }

  /// Wipes stats and path progress (Settings > Reset).
  Future<void> resetProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyStats);
    await prefs.remove(_keyPath);
  }
}
