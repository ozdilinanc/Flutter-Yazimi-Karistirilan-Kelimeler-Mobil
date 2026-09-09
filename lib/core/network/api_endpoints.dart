import '../config/app_config.dart';

/// Centralized endpoint definitions for the .NET Web API & SignalR Hub.
/// No endpoint strings are hardcoded across repositories.
class ApiEndpoints {
  // Base dynamically resolved URLs
  static String get baseUrl => AppConfig.apiBaseUrl;
  static String get signalRHub => AppConfig.signalRHubUrl;

  // Leaderboard & Friends (.NET Web API)
  static String get globalLeaderboard => '$baseUrl/api/leaderboard/global';
  static String get friendsLeaderboard => '$baseUrl/api/friends/leaderboard';
  static String get addFriend => '$baseUrl/api/friends/add';
  static String get userProfile => '$baseUrl/api/user/profile';

  // Words & Statistics (.NET Web API)
  static String get syncWords => '$baseUrl/api/words/sync';
  static String get submitQuizResult => '$baseUrl/api/stats/submit-result';

  // Real-time Matchmaking (SignalR Hub action & fallback endpoint)
  static String get matchmakingQueue => '$baseUrl/api/matchmaking/join';
}
