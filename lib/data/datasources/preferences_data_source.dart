import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_stats_model.dart';

class PreferencesDataSource {
  static const String _keyStats = 'user_stats_v1';
  static const String _keyThemeMode = 'app_theme_mode';
  static const String _keySoundEnabled = 'sound_effects_enabled';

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
}
