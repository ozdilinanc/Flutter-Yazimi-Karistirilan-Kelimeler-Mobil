import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/leaderboard_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../settings/settings_page.dart';
import '../widgets/custom_segmented_pill.dart';
import 'profile_header_widget.dart';

class ProfileAndLeaderboardPage extends StatefulWidget {
  const ProfileAndLeaderboardPage({super.key});

  @override
  State<ProfileAndLeaderboardPage> createState() =>
      _ProfileAndLeaderboardPageState();
}

class _ProfileAndLeaderboardPageState extends State<ProfileAndLeaderboardPage> {
  int _selectedTab = 0; // 0: Rozetler, 1: Arkadaşlar, 2: Sıralama

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatsViewModel>().loadStats();
      context.read<LeaderboardViewModel>().loadLeaderboards();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statsVm = context.watch<StatsViewModel>();
    final lbVm = context.watch<LeaderboardViewModel>();

    final totalScore = statsVm.stats.totalCorrect * 15;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Profile Header (Avatar, Name, XP, Settings Gear)
            ProfileHeaderWidget(
              displayName: 'Asimptot',
              totalXP: totalScore,
              onSettingsTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),

            // Segmented Pill Menu [ ROZETLER | ARKADAŞLAR | SIRALAMA ]
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: CustomSegmentedPill(
                segments: const ['ROZETLER', 'ARKADAŞLAR', 'SIRALAMA'],
                selectedIndex: _selectedTab,
                onSegmentSelected: (index) {
                  setState(() {
                    _selectedTab = index;
                  });
                },
              ),
            ),
            const SizedBox(height: 16),

            // Content Card Area
            Expanded(
              child: Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: _buildTabContent(_selectedTab, statsVm, lbVm, isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(
    int tabIndex,
    StatsViewModel statsVm,
    LeaderboardViewModel lbVm,
    bool isDark,
  ) {
    switch (tabIndex) {
      case 0:
        return _buildBadgesList(statsVm, isDark);
      case 1:
        return _buildFriendsList(lbVm, isDark);
      case 2:
        return _buildLeaderboardList(lbVm, isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // 1. BADGES (ROZETLER) TAB
  Widget _buildBadgesList(StatsViewModel statsVm, bool isDark) {
    final achievements = statsVm.achievements;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: achievements.length,
      separatorBuilder: (_, _) => const Divider(height: 24, thickness: 0.8),
      itemBuilder: (context, index) {
        final item = achievements[index];

        return Row(
          children: [
            // Squircle Badge Icon
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: item.isUnlocked
                    ? AppColors.amber.withValues(alpha: 0.15)
                    : (isDark
                        ? AppColors.surfaceElevatedDark
                        : AppColors.surfaceElevatedLight),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: item.isUnlocked
                      ? AppColors.amber
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Text(
                  item.icon,
                  style: TextStyle(
                    fontSize: 24,
                    color: item.isUnlocked ? null : Colors.grey,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),

            // Badge Title & Description
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),

            // Checkmark or Lock
            if (item.isUnlocked)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.teal,
                size: 24,
              )
            else
              Text(
                '%${(item.progress * 100).toInt()}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
          ],
        );
      },
    );
  }

  // 2. FRIENDS (ARKADAŞLAR) TAB
  Widget _buildFriendsList(LeaderboardViewModel lbVm, bool isDark) {
    final friends = lbVm.currentList.where((u) => u.isFriend).toList();

    return Column(
      children: [
        // Add Friend Bar
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Kayıtlı Arkadaşlar (${friends.length})',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimaryLight,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  _showAddFriendDialog(context, lbVm);
                },
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                label: const Text('Arkadaş Ekle'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),

        // List
        Expanded(
          child: friends.isEmpty
              ? Center(
                  child: Text(
                    'Henüz arkadaşın bulunmuyor.\nYeni arkadaş ekleyip yarışabilirsin!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 12),
                  itemCount: friends.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 20, thickness: 0.8),
                  itemBuilder: (context, index) {
                    final friend = friends[index];

                    return Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor:
                              AppColors.primary.withValues(alpha: 0.15),
                          child: Text(
                            friend.displayName.isNotEmpty
                                ? friend.displayName[0].toUpperCase()
                                : 'A',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                friend.displayName,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimaryLight,
                                ),
                              ),
                              Text(
                                '${friend.totalScore} XP',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.tealLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${friend.streakDays}🔥',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.tealDark,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  // 3. SCORES / LEADERBOARD (SIRALAMA) TAB
  Widget _buildLeaderboardList(LeaderboardViewModel lbVm, bool isDark) {
    final list = lbVm.currentList;

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      itemCount: list.length,
      separatorBuilder: (_, _) => const Divider(height: 20, thickness: 0.8),
      itemBuilder: (context, index) {
        final user = list[index];
        final rank = index + 1;

        Color? rankColor;
        if (rank == 1) rankColor = AppColors.amber;
        if (rank == 2) rankColor = const Color(0xFF94A3B8);
        if (rank == 3) rankColor = const Color(0xFFCD7F32);

        return Row(
          children: [
            // Rank Number
            SizedBox(
              width: 28,
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: rankColor ??
                      (isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Avatar
            CircleAvatar(
              radius: 20,
              backgroundColor: rankColor != null
                  ? rankColor.withValues(alpha: 0.2)
                  : AppColors.primary.withValues(alpha: 0.15),
              child: Text(
                user.displayName.isNotEmpty
                    ? user.displayName[0].toUpperCase()
                    : 'U',
                style: TextStyle(
                  color: rankColor ?? AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Name & XP
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.displayName,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimaryLight,
                    ),
                  ),
                  Text(
                    '${user.totalScore} XP',
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                    ),
                  ),
                ],
              ),
            ),

            if (rank <= 3)
              Text(
                rank == 1 ? '🥇' : (rank == 2 ? '🥈' : '🥉'),
                style: const TextStyle(fontSize: 20),
              ),
          ],
        );
      },
    );
  }

  void _showAddFriendDialog(BuildContext context, LeaderboardViewModel lbVm) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Arkadaş Ekle'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            hintText: 'Kullanıcı adı girin...',
            prefixIcon: Icon(Icons.person_search_rounded),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                await lbVm.addFriend(controller.text.trim());
                if (context.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
  }
}
