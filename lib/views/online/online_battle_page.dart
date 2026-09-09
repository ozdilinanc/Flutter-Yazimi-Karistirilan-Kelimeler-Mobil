import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/online_game_model.dart';
import '../../viewmodels/online_battle_viewmodel.dart';

class OnlineBattlePage extends StatefulWidget {
  const OnlineBattlePage({super.key});

  @override
  State<OnlineBattlePage> createState() => _OnlineBattlePageState();
}

class _OnlineBattlePageState extends State<OnlineBattlePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OnlineBattleViewModel>().startMatchmaking(playerName: 'Asimptot');
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final vm = context.watch<OnlineBattleViewModel>();

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Çevrim İçi Kapışma (1v1)'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            vm.reset();
            Navigator.of(context).pop();
          },
        ),
      ),
      body: SafeArea(
        child: _buildBody(vm, isDark),
      ),
    );
  }

  Widget _buildBody(OnlineBattleViewModel vm, bool isDark) {
    switch (vm.status) {
      case OnlineMatchStatus.searching:
        return _buildSearchingView(isDark);
      case OnlineMatchStatus.matched:
        return _buildMatchedView(vm, isDark);
      case OnlineMatchStatus.roundActive:
      case OnlineMatchStatus.roundFinished:
        return _buildRoundView(vm, isDark);
      case OnlineMatchStatus.matchFinished:
        return _buildMatchFinishedView(vm, isDark);
      default:
        return const Center(child: CircularProgressIndicator());
    }
  }

  // 1. Searching View (Radar Pulse)
  Widget _buildSearchingView(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.15),
            ),
            child: const Center(
              child: Icon(
                Icons.radar_rounded,
                size: 64,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Rakip Aranıyor...',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '.NET sunucusuna bağlanılıyor, uygun bir dil avcısı eşleştiriliyor.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
            ),
          ),
        ],
      ),
    );
  }

  // 2. Matched View (VS Screen)
  Widget _buildMatchedView(OnlineBattleViewModel vm, bool isDark) {
    final session = vm.session;
    if (session == null) return const SizedBox.shrink();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'EŞLEŞME SAĞLANDI!',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: AppColors.teal,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 36),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _PlayerBadge(name: session.me.displayName, color: AppColors.primary),
                const Text(
                  'VS',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: AppColors.orange,
                  ),
                ),
                _PlayerBadge(name: session.opponent.displayName, color: AppColors.purple),
              ],
            ),
            const SizedBox(height: 48),
            const Text('Oyun birazdan başlıyor...'),
          ],
        ),
      ),
    );
  }

  // 3. Round Gameplay View
  Widget _buildRoundView(OnlineBattleViewModel vm, bool isDark) {
    final session = vm.session;
    final round = session?.currentRound;
    if (session == null || round == null) return const SizedBox.shrink();

    return Column(
      children: [
        // Live Scoreboard Bar
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Player Score
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.me.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    '${vm.myScore} P',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),

              // Timer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.orange.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${vm.secondsLeft}s',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ),

              // Opponent Score
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    session.opponent.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  Text(
                    '${vm.opponentScore} P',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: AppColors.purple,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Question Title
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Text(
            'Tur ${round.roundIndex + 1} / ${round.totalRounds}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.teal),
          ),
        ),

        Text(
          'Hangisi Doğrudur?',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
          ),
        ),
        const SizedBox(height: 32),

        // 2 Big Options
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: round.options.length,
            separatorBuilder: (_, _) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final option = round.options[index];
              final isSelected = vm.mySelectedOption == index;
              final isCorrect = index == round.correctOptionIndex;

              Color borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
              Color bgColor = isDark ? AppColors.surfaceDark : Colors.white;

              if (vm.status == OnlineMatchStatus.roundFinished) {
                if (isCorrect) {
                  borderColor = AppColors.teal;
                  bgColor = AppColors.tealLight;
                } else if (isSelected) {
                  borderColor = AppColors.wrong;
                  bgColor = AppColors.wrongLight;
                }
              } else if (isSelected) {
                borderColor = AppColors.primary;
              }

              return GestureDetector(
                onTap: () => vm.submitAnswer(index),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: borderColor, width: isSelected ? 2.5 : 1.2),
                  ),
                  child: Center(
                    child: Text(
                      option,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // 4. Match Finished View
  Widget _buildMatchFinishedView(OnlineBattleViewModel vm, bool isDark) {
    final won = vm.myScore >= vm.opponentScore;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(won ? '🏆' : '🤝', style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 16),
            Text(
              won ? 'KAZANDIN!' : 'GÜZEL MÜCADELE!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: won ? AppColors.teal : AppColors.orange,
              ),
            ),
            const SizedBox(height: 12),
            Text('Sen: ${vm.myScore} P  •  Rakip: ${vm.opponentScore} P'),
            const SizedBox(height: 36),
            ElevatedButton(
              onPressed: () {
                vm.startMatchmaking(playerName: 'Asimptot');
              },
              child: const Text('Yeni Maç Başlat'),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlayerBadge extends StatelessWidget {
  final String name;
  final Color color;

  const _PlayerBadge({required this.name, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: color.withValues(alpha: 0.2),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : 'P',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color),
          ),
        ),
        const SizedBox(height: 10),
        Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}
