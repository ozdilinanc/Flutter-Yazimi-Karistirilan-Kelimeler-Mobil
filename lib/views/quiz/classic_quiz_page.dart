import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/classic_quiz_viewmodel.dart';
import 'quiz_result_dialog.dart';
import 'quiz_top_bar.dart';

class ClassicQuizPage extends StatefulWidget {
  final int questionCount;
  final List<String>? specificWordIds;
  final String title;

  const ClassicQuizPage({
    super.key,
    this.questionCount = 10,
    this.specificWordIds,
    this.title = 'İkilem Testi',
  });

  @override
  State<ClassicQuizPage> createState() => _ClassicQuizPageState();
}

class _ClassicQuizPageState extends State<ClassicQuizPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ClassicQuizViewModel>().startQuiz(
            questionCount: widget.questionCount,
            specificWordIds: widget.specificWordIds,
          );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final vm = context.watch<ClassicQuizViewModel>();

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

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Progress Bar & Close Button (Design Screen 2)
            QuizTopBar(
              onClose: () => Navigator.of(context).pop(),
              progress: vm.progress,
              counterText: '${vm.currentIndex + 1} / ${vm.questions.length}',
              combo: vm.combo,
            ),

            // Main Question and Options Area
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Centered Question Title
                    Text(
                      'Hangisinin yazımı doğrudur?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceElevatedDark
                            : const Color(0xFFEDF2F7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        question.word.quizLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondaryLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 36),

                    // 2 Big Option Cards (Design Screen 2 style)
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: question.options.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final optionText = question.options[index];
                        final isSelected = vm.selectedOptionIndex == index;
                        final isCorrectOption =
                            index == question.correctOptionIndex;

                        Color borderColor =
                            isDark ? AppColors.borderDark : AppColors.borderLight;
                        Color backgroundColor =
                            isDark ? AppColors.surfaceDark : Colors.white;
                        Color textColor = isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimaryLight;

                        if (vm.isAnswerSubmitted) {
                          if (isCorrectOption) {
                            borderColor = AppColors.teal;
                            backgroundColor = AppColors.tealLight;
                            textColor = AppColors.tealDark;
                          } else if (isSelected && !isCorrectOption) {
                            borderColor = AppColors.wrong;
                            backgroundColor = AppColors.wrongLight;
                            textColor = AppColors.wrong;
                          }
                        }

                        return GestureDetector(
                          onTap: () {
                            if (!vm.isAnswerSubmitted) {
                              vm.selectOption(index);
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 24),
                            decoration: BoxDecoration(
                              color: backgroundColor,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: borderColor,
                                width: isSelected || (vm.isAnswerSubmitted && isCorrectOption)
                                    ? 2.5
                                    : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                      alpha: isDark ? 0.2 : 0.04),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                // Option letter pill (A, B)
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.surfaceElevatedDark
                                        : const Color(0xFFF1F4FA),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Center(
                                    child: Text(
                                      index == 0 ? 'A' : 'B',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),

                                // Word text
                                Expanded(
                                  child: Text(
                                    optionText,
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      color: textColor,
                                    ),
                                  ),
                                ),

                                // Status icon on submission
                                if (vm.isAnswerSubmitted) ...[
                                  if (isCorrectOption)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: AppColors.teal,
                                      size: 26,
                                    )
                                  else if (isSelected)
                                    const Icon(
                                      Icons.cancel_rounded,
                                      color: AppColors.wrong,
                                      size: 26,
                                    ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    // Tip / Explanation Accordion when submitted
                    if (vm.isAnswerSubmitted &&
                        question.word.tip.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.amber.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.amber.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('💡', style: TextStyle(fontSize: 22)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Püf Noktası',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: AppColors.amber,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    question.word.tip,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: isDark
                                          ? AppColors.textPrimaryDark
                                          : AppColors.textPrimaryLight,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.1, end: 0),
                    ],
                  ],
                ),
              ),
            ),

            // Bottom Pinned "DEVAM ET ➔" Button (Matches Design Screen 2)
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
                                  vm.startQuiz(
                                    questionCount: widget.questionCount,
                                    specificWordIds: widget.specificWordIds,
                                  );
                                },
                                onGoHome: () {
                                  Navigator.of(context).pop(); // dialog
                                  Navigator.of(context).pop(); // quiz page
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
