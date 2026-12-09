import 'package:flutter/material.dart';
import '../data/datasources/preferences_data_source.dart';

/// Appearance setting: follow the system, light, dark, or the yellow
/// neo-brutalist theme ("Sarı").
enum AppearanceChoice { system, light, dark, sari }

class ThemeViewModel extends ChangeNotifier {
  final PreferencesDataSource _prefs;
  ThemeViewModel({PreferencesDataSource? prefsDataSource})
      : _prefs = prefsDataSource ?? PreferencesDataSource();

  AppearanceChoice _choice = AppearanceChoice.system;
  AppearanceChoice get choice => _choice;
  bool get isSari => _choice == AppearanceChoice.sari;

  ThemeMode get themeMode => switch (_choice) {
        AppearanceChoice.light || AppearanceChoice.sari => ThemeMode.light,
        AppearanceChoice.dark => ThemeMode.dark,
        AppearanceChoice.system => ThemeMode.system,
      };

  Future<void> initialize() async {
    final saved = await _prefs.getThemeChoice();
    _choice = AppearanceChoice.values.firstWhere(
      (c) => c.name == saved,
      orElse: () => AppearanceChoice.system,
    );
    notifyListeners();
  }

  Future<void> setChoice(AppearanceChoice choice) async {
    if (choice == _choice) return;
    _choice = choice;
    await _prefs.setThemeChoice(choice.name);
    notifyListeners();
  }
}
