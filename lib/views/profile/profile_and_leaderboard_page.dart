import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../settings/settings_page.dart';
import 'profile_header_widget.dart';

class ProfileAndLeaderboardPage extends StatefulWidget {
  const ProfileAndLeaderboardPage({super.key});

  @override
  State<ProfileAndLeaderboardPage> createState() =>
      _ProfileAndLeaderboardPageState();
}

class _ProfileAndLeaderboardPageState extends State<ProfileAndLeaderboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<StatsViewModel>().loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statsVm = context.watch<StatsViewModel>();

    final totalScore = statsVm.stats.totalCorrect * 15;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Profile Header (Avatar, Name, XP, Settings Gear)
            ProfileHeaderWidget(
              displayName: 'Profilim',
              totalXP: totalScore,
              onSettingsTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsPage()),
                );
              },
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Rozetler',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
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
                  child: _buildBadgesList(statsVm, isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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

}
