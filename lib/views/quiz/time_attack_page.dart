import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/time_attack_viewmodel.dart';
import 'quiz_result_dialog.dart';

class TimeAttackPage extends StatefulWidget {
  const TimeAttackPage({super.key});

  @override
  State<TimeAttackPage> createState() => _TimeAttackPageState();
}

class _TimeAttackPageState extends State<TimeAttackPage> {
  bool _resultShown = false;
  late final TimeAttackViewModel _vm = context.read<TimeAttackViewModel>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _vm.startGame();
    });
  }

  @override
  void dispose() {
    // Covers the system back gesture too: never leave the clock running.
    if (!_vm.isGameOver) _vm.abandonGame(notify: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final vm = context.watch<TimeAttackViewModel>();

    // If game over, show results exactly once, and only while this page is on top.
    if (vm.isGameOver && vm.lastResult != null && !_resultShown) {
      _resultShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => QuizResultDialog(
            result: vm.lastResult!,
            onPlayAgain: () {
              Navigator.of(context).pop();
              _resultShown = false;
              vm.startGame();
            },
            onGoHome: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
          ),
        );
      });
    }

    final question = vm.currentQuestion;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Bar with Timer
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 28),
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                    onPressed: () {
                      vm.abandonGame();
                      Navigator.of(context).pop();
                    },
                  ),
                  const SizedBox(width: 8),

                  // Timer Bar
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Kalan Süre',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondaryLight,
                              ),
                            ),
                            Text(
                              '${vm.secondsRemaining}s',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: vm.secondsRemaining <= 10
                                    ? AppColors.wrong
                                    : AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: (vm.secondsRemaining / TimeAttackViewModel.initialDurationSeconds).clamp(0.0, 1.0),
                            minHeight: 10,
                            backgroundColor: isDark
                                ? AppColors.surfaceElevatedDark
                                : const Color(0xFFE2E8F0),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              vm.secondsRemaining <= 10
                                  ? AppColors.wrong
                                  : AppColors.teal,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),

                  // Score Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.amber.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.bolt_rounded, color: AppColors.amber, size: 20),
                        const SizedBox(width: 2),
                        Text(
                          '${vm.score}',
                          style: const TextStyle(
                            color: AppColors.amber,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Question & Fast Options
            Expanded(
              child: question == null
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (vm.combo > 1) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                '${vm.combo}x KOMBO! 🔥',
                                style: const TextStyle(
                                  color: AppColors.orange,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          Text(
                            'Hangisinin yazımı doğrudur?',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                            ),
                          ),
                          const SizedBox(height: 36),

                          // 2 Rapid Options
                          ...List.generate(question.options.length, (index) {
                            final option = question.options[index];
                            final isFeedback = vm.feedbackOptionIndex == index;
                            final isCorrect = vm.isFeedbackCorrect;

                            Color borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
                            Color bgColor = isDark ? AppColors.surfaceDark : Colors.white;

                            if (isFeedback) {
                              if (isCorrect == true) {
                                borderColor = AppColors.teal;
                                bgColor = AppColors.tealLight;
                              } else {
                                borderColor = AppColors.wrong;
                                bgColor = AppColors.wrongLight;
                              }
                            }

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: GestureDetector(
                                onTap: () => vm.answer(index),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                      color: borderColor,
                                      width: isFeedback ? 2.5 : 1.2,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                                        blurRadius: 14,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: Text(
                                      option,
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? AppColors.textPrimaryDark
                                            : AppColors.textPrimaryLight,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
