import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/word_model.dart';
import '../../viewmodels/dictionary_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../online/online_battle_page.dart';
import '../quiz/classic_quiz_page.dart';
import '../quiz/time_attack_page.dart';
import '../quiz/true_false_quiz_page.dart';
import '../review/mistakes_review_page.dart';
import '../widgets/animated_game_card.dart';
import '../widgets/daily_word_card.dart';
import '../widgets/streak_bar_widget.dart';

class HomePage extends StatelessWidget {
  final ValueChanged<int>? onNavigateTab;

  const HomePage({super.key, this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final statsVm = context.watch<StatsViewModel>();
    final dictVm = context.watch<DictionaryViewModel>();

    final stats = statsVm.stats;
    final totalScore = stats.totalCorrect * 15;

    // Word of the day (first word or random)
    final dailyWord = dictVm.filteredWords.isNotEmpty
        ? dictVm.filteredWords.first
        : const WordModel(
            id: 'w1',
            correct: 'Yalnız',
            wrongVariants: ['Yanlız'],
            category: 'Günlük Yaşam',
            meaning: 'Yanında başkaları bulunmayan, tek başına olan.',
            exampleSentence: 'Akşamları evde yalnız kalıp kitap okumayı severim.',
            tip: '“Yalın” (tek, sade) kökünden gelir, “l” önce gelir.',
          );

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Top Greeting Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Merhaba, Asimptot 👋',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimaryLight,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Bugün kaç kelime öğreneceksin?',
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ],
                  ),

                  // XP Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.amber.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded, color: AppColors.amber, size: 20),
                        const SizedBox(width: 4),
                        Text(
                          '$totalScore XP',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: AppColors.amber,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 2. Weekly Streak Bar
              StreakBarWidget(
                currentStreak: stats.currentStreakDays,
                weeklyDays: stats.weeklyActiveDays,
              ),
              const SizedBox(height: 20),

              // 3. Daily Word Spotlight
              DailyWordCard(
                word: dailyWord,
                onTap: () {
                  onNavigateTab?.call(1); // switch to dictionary
                },
              ),
              const SizedBox(height: 24),

              // 4. Game Modes Header
              Text(
                'Oyun & Test Modları',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimaryLight,
                ),
              ),
              const SizedBox(height: 12),

              // Mode 1: İkilem (2 Şık)
              AnimatedGameCard(
                title: 'İkilem Testi',
                subtitle: 'İki seçenekten doğru olanı hızlıca seç',
                icon: Icons.splitscreen_rounded,
                gradientColors: const [Color(0xFF3D5CFF), Color(0xFF657EFF)],
                badgeText: 'Popüler',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ClassicQuizPage()),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Mode 2: Doğru mu? Yanlış mı?
              AnimatedGameCard(
                title: 'Doğru mu? Yanlış mı?',
                subtitle: 'Gösterilen kelimenin imlasına anında karar ver',
                icon: Icons.flaky_rounded,
                gradientColors: const [Color(0xFF00D2B4), Color(0xFF00A890)],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TrueFalseQuizPage()),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Mode 3: Zamana Karşı
              AnimatedGameCard(
                title: 'Zamana Karşı',
                subtitle: '60 saniyede kaç kelime çözebilirsin? Kombo yap!',
                icon: Icons.timer_outlined,
                gradientColors: const [Color(0xFFFF7A00), Color(0xFFFFB800)],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TimeAttackPage()),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Mode 4: Online 1v1 Kapışma
              AnimatedGameCard(
                title: 'Online 1v1 Kapışma',
                subtitle: 'Canlı rakiple aynı anda yarış, kim daha hızlı?',
                icon: Icons.sports_esports_rounded,
                gradientColors: const [Color(0xFF8E59FF), Color(0xFF6D28D9)],
                badgeText: '.NET Canlı',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OnlineBattlePage()),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Mode 5: Hata Defterim (Review Mistakes)
              AnimatedGameCard(
                title: 'Hata Defterim',
                subtitle: '${stats.mistakeCounts.length} kelime tekrar edilmeyi bekliyor',
                icon: Icons.auto_stories_rounded,
                gradientColors: const [Color(0xFFFF5A5F), Color(0xFFE11D48)],
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const MistakesReviewPage()),
                  );
                },
              ),
              const SizedBox(height: 24),

              // 5. Grammar Rules Quick Banner
              GestureDetector(
                onTap: () {
                  onNavigateTab?.call(1); // open dictionary & rules
                },
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.surfaceDark : Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.menu_book_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Yazım Kuralları Rehberi',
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
                              '“de/da”, “ki”, birleşik sözcükler ve TDK tüyoları',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
