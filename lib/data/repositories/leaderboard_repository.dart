import '../../core/network/api_endpoints.dart';
import '../models/user_profile_model.dart';

class LeaderboardRepository {
  final String globalEndpoint;
  final String friendsEndpoint;
  final String addFriendEndpoint;

  LeaderboardRepository({
    String? globalEndpoint,
    String? friendsEndpoint,
    String? addFriendEndpoint,
  })  : globalEndpoint = globalEndpoint ?? ApiEndpoints.globalLeaderboard,
        friendsEndpoint = friendsEndpoint ?? ApiEndpoints.friendsLeaderboard,
        addFriendEndpoint = addFriendEndpoint ?? ApiEndpoints.addFriend;

  final List<UserProfileModel> _mockGlobal = const [
    UserProfileModel(
      id: 'u1',
      username: 'dilbilgisi_ustasi',
      displayName: 'Elif Türkmen',
      totalScore: 4850,
      rank: 1,
      streakDays: 24,
      wins: 42,
      losses: 5,
    ),
    UserProfileModel(
      id: 'u2',
      username: 'yazim_kurdu',
      displayName: 'Burak Kaya',
      totalScore: 4320,
      rank: 2,
      streakDays: 18,
      wins: 38,
      losses: 8,
      isFriend: true,
    ),
    UserProfileModel(
      id: 'u3',
      username: 'tdk_profesoru',
      displayName: 'Zeynep Aksoy',
      totalScore: 3950,
      rank: 3,
      streakDays: 14,
      wins: 29,
      losses: 11,
      isFriend: true,
    ),
    UserProfileModel(
      id: 'u4',
      username: 'kelime_avcisi',
      displayName: 'Caner Demir',
      totalScore: 3410,
      rank: 4,
      streakDays: 9,
      wins: 21,
      losses: 14,
    ),
    UserProfileModel(
      id: 'u5',
      username: 'sozcuk_ustasi',
      displayName: 'Selin Aydın',
      totalScore: 2890,
      rank: 5,
      streakDays: 6,
      wins: 15,
      losses: 12,
      isFriend: true,
    ),
  ];

  Future<List<UserProfileModel>> getGlobalLeaderboard() async {
    // TODO: Connect to .NET backend: GET /api/leaderboard/global
    await Future.delayed(const Duration(milliseconds: 300));
    return _mockGlobal;
  }

  Future<List<UserProfileModel>> getFriendsLeaderboard() async {
    // TODO: Connect to .NET backend: GET /api/friends/leaderboard
    await Future.delayed(const Duration(milliseconds: 300));
    return _mockGlobal.where((u) => u.isFriend).toList();
  }

  Future<bool> addFriendByUsername(String username) async {
    // TODO: Connect to .NET backend: POST /api/friends/add
    await Future.delayed(const Duration(milliseconds: 400));
    return true;
  }
}
