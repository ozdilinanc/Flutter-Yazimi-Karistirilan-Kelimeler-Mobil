import 'package:flutter/material.dart';
import '../data/datasources/preferences_data_source.dart';

class ThemeViewModel extends ChangeNotifier {
  final PreferencesDataSource _prefsDataSource;
  bool _isDarkMode = false;
  bool _soundEnabled = true;

  ThemeViewModel({PreferencesDataSource? prefsDataSource})
      : _prefsDataSource = prefsDataSource ?? PreferencesDataSource();

  bool get isDarkMode => _isDarkMode;
  bool get soundEnabled => _soundEnabled;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;

  Future<void> initialize() async {
    _isDarkMode = await _prefsDataSource.getIsDarkMode();
    _soundEnabled = await _prefsDataSource.getSoundEnabled();
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDarkMode = !_isDarkMode;
    await _prefsDataSource.setIsDarkMode(_isDarkMode);
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    _isDarkMode = value;
    await _prefsDataSource.setIsDarkMode(value);
    notifyListeners();
  }

  Future<void> toggleSound() async {
    _soundEnabled = !_soundEnabled;
    await _prefsDataSource.setSoundEnabled(_soundEnabled);
    notifyListeners();
  }
}
