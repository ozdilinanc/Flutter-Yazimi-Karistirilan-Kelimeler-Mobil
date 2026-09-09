import 'package:flutter/foundation.dart';
import '../data/models/user_profile_model.dart';
import '../data/repositories/leaderboard_repository.dart';

class LeaderboardViewModel extends ChangeNotifier {
  final LeaderboardRepository _repository;

  LeaderboardViewModel({LeaderboardRepository? repository})
      : _repository = repository ?? LeaderboardRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  int _selectedTabIndex = 0; // 0: Genel, 1: Arkadaşlar
  int get selectedTabIndex => _selectedTabIndex;

  List<UserProfileModel> _globalList = [];
  List<UserProfileModel> _friendsList = [];

  List<UserProfileModel> get currentList =>
      _selectedTabIndex == 0 ? _globalList : _friendsList;

  Future<void> loadLeaderboards() async {
    _isLoading = true;
    notifyListeners();

    _globalList = await _repository.getGlobalLeaderboard();
    _friendsList = await _repository.getFriendsLeaderboard();

    _isLoading = false;
    notifyListeners();
  }

  void switchTab(int index) {
    if (_selectedTabIndex == index) return;
    _selectedTabIndex = index;
    notifyListeners();
  }

  Future<bool> addFriend(String username) async {
    final success = await _repository.addFriendByUsername(username);
    if (success) {
      await loadLeaderboards();
    }
    return success;
  }
}
