import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingViewModel extends ChangeNotifier {
  static const String _keySeen = 'has_seen_onboarding_v1';

  int _currentPage = 0;
  int get currentPage => _currentPage;

  bool _isFirstLaunch = true;
  bool get isFirstLaunch => _isFirstLaunch;

  Future<bool> checkFirstLaunch() async {
    final prefs = await SharedPreferences.getInstance();
    _isFirstLaunch = !(prefs.getBool(_keySeen) ?? false);
    return _isFirstLaunch;
  }

  void setPage(int index) {
    _currentPage = index;
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keySeen, true);
    _isFirstLaunch = false;
    notifyListeners();
  }
}
