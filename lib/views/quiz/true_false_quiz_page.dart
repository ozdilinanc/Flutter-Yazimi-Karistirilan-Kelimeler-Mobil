import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/true_false_quiz_viewmodel.dart';
import 'quiz_result_dialog.dart';
import 'quiz_top_bar.dart';

class TrueFalseQuizPage extends StatefulWidget {
  final int questionCount;

  const TrueFalseQuizPage({super.key, this.questionCount = 10});

  @override
  State<TrueFalseQuizPage> createState() => _TrueFalseQuizPageState();
}

class _TrueFalseQuizPageState extends State<TrueFalseQuizPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TrueFalseQuizViewModel>().startQuiz(
            questionCount: widget.questionCount,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final vm = context.watch<TrueFalseQuizViewModel>();

    if (vm.isLoading) {
      return Scaffold(
        backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
        body: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final question = vm.currentQuestion;
    if (question == null) {
      return Scaffold(
        body: Center(
          child: Text('Soru bulunamadı.',
              style: TextStyle(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight)),
        ),
      );
    }

    final displayedWord = question.options.first;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            QuizTopBar(
              onClose: () => Navigator.of(context).pop(),
              progress: vm.progress,
              counterText: '${vm.currentIndex + 1} / ${vm.questions.length}',
              combo: vm.combo,
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 12),
                    Text(
                      'Bu sözcüğün yazımı doğru mu?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Word Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
                      decoration: BoxDecoration(
                        color: isDark ? AppColors.surfaceDark : Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: isDark ? AppColors.borderDark : AppColors.borderLight,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            displayedWord,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimaryLight,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            question.word.quizLabel,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondaryLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // 2 Choice Buttons (DOĞRU / YANLIŞ)
                    Row(
                      children: [
                        // DOĞRU BUTTON
                        Expanded(
                          child: _DecisionButton(
                            label: 'DOĞRU',
                            icon: Icons.check_circle_outline_rounded,
                            activeColor: AppColors.teal,
                            isSelected: vm.userAnswer == true,
                            isAnswerSubmitted: vm.isAnswerSubmitted,
                            isCorrectSelection: question.isWordActuallyCorrect == true,
                            onTap: () {
                              if (!vm.isAnswerSubmitted) {
                                vm.answer(true);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16),

                        // YANLIŞ BUTTON
                        Expanded(
                          child: _DecisionButton(
                            label: 'YANLIŞ',
                            icon: Icons.cancel_outlined,
                            activeColor: AppColors.wrong,
                            isSelected: vm.userAnswer == false,
                            isAnswerSubmitted: vm.isAnswerSubmitted,
                            isCorrectSelection: question.isWordActuallyCorrect == false,
                            onTap: () {
                              if (!vm.isAnswerSubmitted) {
                                vm.answer(false);
                              }
                            },
                          ),
                        ),
                      ],
                    ),

                    // Explanation Box on Answer
                    if (vm.isAnswerSubmitted) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceElevatedDark
                              : const Color(0xFFF1F4FA),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: vm.isLastAnswerCorrect == true
                                ? AppColors.teal.withValues(alpha: 0.5)
                                : AppColors.wrong.withValues(alpha: 0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  vm.isLastAnswerCorrect == true
                                      ? Icons.check_circle_rounded
                                      : Icons.cancel_rounded,
                                  color: vm.isLastAnswerCorrect == true
                                      ? AppColors.teal
                                      : AppColors.wrong,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  vm.isLastAnswerCorrect == true
                                      ? 'Tebrikler! Doğru Bildin.'
                                      : 'Hatalı Seçim!',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: vm.isLastAnswerCorrect == true
                                        ? AppColors.teal
                                        : AppColors.wrong,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Doğru Yazılışı: ${question.word.correct}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.teal,
                              ),
                            ),
                            if (question.word.tip.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                '💡 ${question.word.tip}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ).animate().fadeIn(duration: 200.ms),
                    ],
                  ],
                ),
              ),
            ),

            // Pinned Bottom Button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: ElevatedButton(
                onPressed: vm.isAnswerSubmitted
                    ? () async {
                        if (vm.currentIndex + 1 < vm.questions.length) {
                          vm.nextQuestion();
                        } else {
                          await vm.nextQuestion();
                          if (context.mounted && vm.lastResult != null) {
                            showDialog(
                              context: context,
                              barrierDismissible: false,
                              builder: (_) => QuizResultDialog(
                                result: vm.lastResult!,
                                onPlayAgain: () {
                                  Navigator.of(context).pop();
                                  vm.startQuiz(questionCount: widget.questionCount);
                                },
                                onGoHome: () {
                                  Navigator.of(context).pop();
                                  Navigator.of(context).pop();
                                },
                              ),
                            );
                          }
                        }
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: isDark
                      ? AppColors.surfaceElevatedDark
                      : const Color(0xFFD8DFEC),
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 58),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      vm.currentIndex + 1 < vm.questions.length
                          ? 'DEVAM ET'
                          : 'SONUÇLARI GÖR',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 20, color: Colors.white),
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

class _DecisionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color activeColor;
  final bool isSelected;
  final bool isAnswerSubmitted;
  final bool isCorrectSelection;
  final VoidCallback onTap;

  const _DecisionButton({
    required this.label,
    required this.icon,
    required this.activeColor,
    required this.isSelected,
    required this.isAnswerSubmitted,
    required this.isCorrectSelection,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    Color bgColor = isDark ? AppColors.surfaceDark : Colors.white;
    Color contentColor =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight;

    if (isAnswerSubmitted) {
      if (isCorrectSelection) {
        borderColor = AppColors.teal;
        bgColor = AppColors.tealLight;
        contentColor = AppColors.tealDark;
      } else if (isSelected && !isCorrectSelection) {
        borderColor = AppColors.wrong;
        bgColor = AppColors.wrongLight;
        contentColor = AppColors.wrong;
      }
    } else if (isSelected) {
      borderColor = activeColor;
      contentColor = activeColor;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 22),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: isSelected || (isAnswerSubmitted && isCorrectSelection)
                ? 2.5
                : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: contentColor, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: contentColor,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
