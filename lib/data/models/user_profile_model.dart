class UserProfileModel {
  final String id;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final int totalScore;
  final int rank;
  final int streakDays;
  final bool isFriend;
  final int wins;
  final int losses;

  const UserProfileModel({
    required this.id,
    required this.username,
    required this.displayName,
    this.avatarUrl,
    required this.totalScore,
    required this.rank,
    required this.streakDays,
    this.isFriend = false,
    this.wins = 0,
    this.losses = 0,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String,
      username: json['username'] as String? ?? 'oyuncu',
      displayName: json['displayName'] as String? ?? 'Oyuncu',
      avatarUrl: json['avatarUrl'] as String?,
      totalScore: json['totalScore'] as int? ?? 0,
      rank: json['rank'] as int? ?? 0,
      streakDays: json['streakDays'] as int? ?? 0,
      isFriend: json['isFriend'] as bool? ?? false,
      wins: json['wins'] as int? ?? 0,
      losses: json['losses'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'totalScore': totalScore,
      'rank': rank,
      'streakDays': streakDays,
      'isFriend': isFriend,
      'wins': wins,
      'losses': losses,
    };
  }
}
