import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/sound/sound_service.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/practice.dart';
import '../../viewmodels/time_attack_viewmodel.dart';
import '../components/ui.dart';
import '../practice/session_result_view.dart';

/// 60 seconds, as many right answers as you can. A wrong answer costs
/// two seconds.
class TimeAttackPage extends StatefulWidget {
  const TimeAttackPage({super.key});

  @override
  State<TimeAttackPage> createState() => _TimeAttackPageState();
}

class _TimeAttackPageState extends State<TimeAttackPage> {
  late final TimeAttackViewModel _vm = context.read<TimeAttackViewModel>();
  bool _started = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.loadBest());
  }

  @override
  void dispose() {
    // Covers the system back gesture too: never leave the clock running.
    if (!_vm.isGameOver) _vm.abandonGame(notify: false);
    super.dispose();
  }

  void _start() {
    setState(() => _started = true);
    _vm.startGame();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<TimeAttackViewModel>();
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;

    Widget body;
    if (!_started) {
      body = _Intro(
        bestCorrect: vm.bestCorrect,
        onStart: _start,
        onClose: () => Navigator.pop(context),
      );
    } else if (vm.isGameOver && vm.lastResult != null) {
      final r = vm.lastResult!;
      final highlight = vm.isNewRecord
          ? 'Yeni rekor · ${r.correctCount} doğru'
          : (vm.bestCorrect > 0 ? 'Rekorun: ${vm.bestCorrect} doğru' : null);
      body = SessionResultView(
        title: '60 saniye',
        highlight: highlight,
        showRetry: true,
        outcome: SessionOutcome(
          kind: SessionKind.quickChoice,
          total: r.totalQuestions,
          correct: r.correctCount,
          missedWords: r.wrongWords.toSet().toList(),
          missedSentences: const [],
          passed: true,
        ),
        onDone: () => Navigator.pop(context),
        onRetry: _start,
      );
    } else {
      final q = vm.currentQuestion;
      final secs = vm.secondsRemaining;
      body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    vm.abandonGame();
                    Navigator.pop(context);
                  },
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: ThinProgress(
                    value: secs / TimeAttackViewModel.initialDurationSeconds,
                    color: secs <= 10 ? p.red : p.ink,
                  ),
                ),
                const SizedBox(width: 14),
                SizedBox(
                  width: 28,
                  child: Text(
                    '$secs',
                    textAlign: TextAlign.end,
                    style: t.titleMedium!.copyWith(
                      color: secs <= 10 ? p.red : p.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: q == null
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Eyebrow('Hangisi doğru yazılmış?'),
                        const SizedBox(height: 20),
                        for (var i = 0; i < q.options.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _FastOption(
                            text: q.options[i],
                            feedback: vm.feedbackOptionIndex == i
                                ? vm.isFeedbackCorrect
                                : null,
                            onTap: () {
                              final ok = i == q.correctOptionIndex;
                              ok
                                  ? HapticFeedback.selectionClick()
                                  : HapticFeedback.mediumImpact();
                              SoundService.instance.play(ok);
                              vm.answer(i);
                            },
                          ),
                        ],
                        const Spacer(),
                        Center(
                          child: Column(
                            children: [
                              Text.rich(
                                TextSpan(children: [
                                  TextSpan(
                                    text: '${vm.correctCount}',
                                    style: AppType.serif(size: 40, color: p.ink),
                                  ),
                                  TextSpan(text: '  doğru', style: t.bodyMedium),
                                ]),
                              ),
                              if (vm.isNewRecord)
                                Text(
                                  'Yeni rekor!',
                                  style: t.bodySmall!.copyWith(
                                    color: p.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              else if (vm.previousBest > 0)
                                Text(
                                  'Rekor: ${vm.previousBest}',
                                  style: t.bodySmall!.copyWith(color: p.inkMuted),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      );
    }

    return Scaffold(body: SafeArea(child: body));
  }
}

class _FastOption extends StatelessWidget {
  final String text;
  final bool? feedback; // null = no feedback on this option
  final VoidCallback onTap;
  const _FastOption({required this.text, required this.feedback, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, border) = switch (feedback) {
      true => (p.greenSoft, p.green),
      false => (p.redSoft, p.red),
      null => (p.surface, p.hairline),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
            color: border, width: (feedback == null ? 1 : 1.6) * (p.bold ? 1.6 : 1)),
        boxShadow: p.bold ? [BoxShadow(color: p.ink, offset: const Offset(3, 4))] : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
            child: Text(text, style: AppType.serif(size: 28, color: p.ink)),
          ),
        ),
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final int bestCorrect;
  final VoidCallback onStart;
  final VoidCallback onClose;
  const _Intro({
    required this.bestCorrect,
    required this.onStart,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconButton(onPressed: onClose, icon: const Icon(Icons.close_rounded)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('60', style: AppType.serif(size: 96, color: p.ink, height: 1)),
                  Text('saniye', style: AppType.serif(size: 28, color: p.inkMuted)),
                  const SizedBox(height: 24),
                  Text('Süre bitmeden olabildiğince çok kelimenin doğrusunu seç.',
                      style: t.bodyLarge),
                  const SizedBox(height: 8),
                  Text('Her yanlış cevap iki saniye götürür.', style: t.bodyMedium),
                  if (bestCorrect > 0) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Rekorun: $bestCorrect doğru',
                      style: t.titleMedium!.copyWith(color: p.ink),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: FilledButton(onPressed: onStart, child: const Text('Başla')),
          ),
        ],
      ),
    );
  }
}
