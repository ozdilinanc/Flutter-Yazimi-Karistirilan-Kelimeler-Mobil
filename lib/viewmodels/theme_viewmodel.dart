import 'package:flutter/material.dart';
import '../data/datasources/preferences_data_source.dart';

/// Appearance setting: follow the system, or force light / dark.
class ThemeViewModel extends ChangeNotifier {
  final PreferencesDataSource _prefs;
  ThemeViewModel({PreferencesDataSource? prefsDataSource})
      : _prefs = prefsDataSource ?? PreferencesDataSource();

  ThemeMode _mode = ThemeMode.system;
  ThemeMode get themeMode => _mode;

  Future<void> initialize() async {
    _mode = switch (await _prefs.getThemeChoice()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    await _prefs.setThemeChoice(switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    });
    notifyListeners();
  }
}
