import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/sound/sound_service.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/duel.dart';
import '../../data/models/practice.dart';
import '../../data/repositories/curriculum_repository.dart';
import '../../data/repositories/stats_repository.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../practice/question_view.dart';

typedef DuelResultBuilder = Widget Function(
    BuildContext context, DuelRun run, VoidCallback onDone);

/// The race itself: ten seconds a question, no explanations in between.
/// When an answer is in (or time runs out) the right option is shown with
/// the points it earned, next to what [ghost] did on the same question, and
/// the next question follows by itself.
class DuelRacePage extends StatefulWidget {
  final String code;
  final List<PracticeQuestion> questions;

  /// An earlier player in the room, replayed question by question. Null when
  /// you are first, or the room's results are not known.
  final DuelPlayer? ghost;
  final DuelResultBuilder resultBuilder;

  const DuelRacePage({
    super.key,
    required this.code,
    required this.questions,
    required this.ghost,
    required this.resultBuilder,
  });

  @override
  State<DuelRacePage> createState() => _DuelRacePageState();
}

class _DuelRacePageState extends State<DuelRacePage> with SingleTickerProviderStateMixin {
  static const _hold = Duration(milliseconds: 2200);

  late final PracticeSessionViewModel _vm;
  late final AnimationController _clock;
  final _watch = Stopwatch();
  final _answers = <DuelAnswer>[];
  Timer? _advance;

  int _mine = 0;
  int _theirs = 0;
  int _lastMine = 0;
  int? _lastTheirs;
  bool _leaving = false;
  bool _advancing = false;

  DuelPlayer? get _ghost {
    final g = widget.ghost;
    return g != null && g.answers.length == widget.questions.length ? g : null;
  }

  @override
  void initState() {
    super.initState();
    _vm = PracticeSessionViewModel(
      kind: SessionKind.duel,
      questions: widget.questions,
      stats: context.read<StatsRepository>(),
      curriculum: context.read<CurriculumRepository>(),
    );
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: DuelScoring.questionMs),
    )..addStatusListener((s) {
        if (s == AnimationStatus.completed) _timeUp();
      });
    _startQuestion();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _clock.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _startQuestion() {
    _clock.forward(from: 0);
    _watch
      ..reset()
      ..start();
  }

  void _answer(int choice) {
    if (_vm.answered || _leaving) return;
    final ms = _watch.elapsedMilliseconds.clamp(0, DuelScoring.questionMs);
    _lock(DuelAnswer(choice, ms));
  }

  void _timeUp() {
    if (_vm.answered || _leaving) return;
    _lock(const DuelAnswer(DuelAnswer.timedOut, DuelScoring.questionMs));
  }

  void _lock(DuelAnswer a) {
    _clock.stop();
    _watch.stop();
    final i = _vm.index;
    final q = widget.questions[i];
    final ok = a.choice == q.correctIndex;
    ok ? HapticFeedback.selectionClick() : HapticFeedback.mediumImpact();
    SoundService.instance.play(ok);

    _answers.add(a);
    _lastMine = DuelScoring.points(correct: ok, ms: a.ms);
    _mine += _lastMine;
    _lastTheirs = _ghost?.pointsAt(i, widget.questions);
    _theirs += _lastTheirs ?? 0;
    _vm.answer(a.choice);
    setState(() {});
    _advance = Timer(_hold, _next);
  }

  Future<void> _next() async {
    _advance?.cancel();
    if (!_vm.answered || _leaving || _advancing) return;
    _advancing = true;
    try {
      if (!_vm.isLast) _clock.value = 0;
      await _vm.next();
      if (!mounted || _vm.outcome != null) {
        if (mounted) setState(() {});
        return;
      }
      setState(() {});
      _startQuestion();
    } finally {
      _advancing = false;
    }
  }

  Future<void> _confirmLeave() async {
    _leaving = true;
    _advance?.cancel();
    _clock.stop();
    _watch.stop();
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Yarışmadan çıkıyor musun?'),
        content: const Text('Bu turdaki cevapların kaydedilmeyecek.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Devam et')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Çık', style: TextStyle(color: Palette.of(ctx).red)),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (leave == true) {
      Navigator.of(context).pop();
      return;
    }
    _leaving = false;
    if (_vm.answered) {
      _advance = Timer(_hold, _next);
    } else {
      _clock.forward();
      _watch.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _vm.outcome != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final outcome = _vm.outcome;
              if (outcome != null) {
                return widget.resultBuilder(
                  context,
                  DuelRun(
                    questions: widget.questions,
                    answers: List.unmodifiable(_answers),
                    missedWords: outcome.missedWords,
                  ),
                  () => Navigator.of(context).pop(),
                );
              }
              return _body(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final q = _vm.current;
    final ghost = _ghost;
    final i = _vm.index;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
          child: Row(
            children: [
              IconButton(
                onPressed: _confirmLeave,
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Kapat',
              ),
              const SizedBox(width: 4),
              Expanded(child: _TimerBar(animation: _clock)),
              const SizedBox(width: 14),
              SizedBox(
                width: 28,
                child: AnimatedBuilder(
                  animation: _clock,
                  builder: (context, _) {
                    final left = ((1 - _clock.value) * DuelScoring.questionMs / 1000).ceil();
                    return Text(
                      '$left',
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: left <= 3 ? Palette.of(context).red : null,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Points(label: 'Sen', points: _mine),
              Expanded(
                child: Text(
                  '${i + 1} / ${_vm.total}',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (ghost != null)
                _Points(label: ghost.name, points: _theirs, end: true)
              else
                const SizedBox(width: 56),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topCenter,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            transitionBuilder: (child, animation) {
              final incoming = child.key == ValueKey(i);
              final slide = Tween<Offset>(
                begin: incoming ? const Offset(0.05, 0) : const Offset(-0.04, 0),
                end: Offset.zero,
              ).animate(animation);
              return IgnorePointer(
                ignoring: !incoming,
                child: FadeTransition(
                  opacity: animation,
                  child: SlideTransition(position: slide, child: child),
                ),
              );
            },
            child: SingleChildScrollView(
              key: ValueKey(i),
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuestionView(question: q, selected: _vm.selected, onAnswer: _answer),
                  if (_vm.answered) ...[
                    const SizedBox(height: 20),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, child) => Opacity(
                        opacity: t,
                        child: Transform.translate(
                          offset: Offset(0, 8 * (1 - t)),
                          child: child,
                        ),
                      ),
                      child: _Reveal(
                        mine: _lastMine,
                        timedOut: _answers.last.isTimeout,
                        ghostName: ghost?.name,
                        ghostPoints: _lastTheirs,
                        ghostTimedOut: ghost != null && ghost.answers[i].isTimeout,
                        onSkip: _next,
                        last: _vm.isLast,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The time left, draining to the left; red for the last three seconds.
class _TimerBar extends StatelessWidget {
  final Animation<double> animation;
  const _TimerBar({required this.animation});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final left = 1 - animation.value;
        final low = left * DuelScoring.questionMs <= 3000;
        return Container(
          height: p.bold ? 10 : 6,
          decoration: BoxDecoration(
            color: p.sunken,
            borderRadius: BorderRadius.circular(6),
            border: p.bold ? Border.all(color: p.ink, width: 1.6) : null,
          ),
          clipBehavior: Clip.antiAlias,
          alignment: Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: left.clamp(0.0, 1.0),
            child: ColoredBox(color: low ? p.red : p.ink),
          ),
        );
      },
    );
  }
}

class _Points extends StatelessWidget {
  final String label;
  final int points;
  final bool end;
  const _Points({required this.label, required this.points, this.end = false});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 56, maxWidth: 110),
      child: Column(
        crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Text(label, style: t.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 2),
          Text(
            '$points',
            style: AppType.serif(size: 28, color: p.ink, weight: FontWeight.w500)
                .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}

/// Shown once the question is answered: my points, and the ghost's.
class _Reveal extends StatelessWidget {
  final int mine;
  final bool timedOut;
  final String? ghostName;
  final int? ghostPoints;
  final bool ghostTimedOut;
  final VoidCallback onSkip;
  final bool last;

  const _Reveal({
    required this.mine,
    required this.timedOut,
    required this.ghostName,
    required this.ghostPoints,
    required this.ghostTimedOut,
    required this.onSkip,
    required this.last,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          context,
          'Sen',
          timedOut ? 'Süre doldu' : (mine > 0 ? 'Doğru' : 'Yanlış'),
          mine,
        ),
        if (ghostName != null && ghostPoints != null) ...[
          Divider(height: 20, color: p.hairline),
          _row(
            context,
            ghostName!,
            ghostTimedOut ? 'Süre doldu' : (ghostPoints! > 0 ? 'Doğru' : 'Yanlış'),
            ghostPoints!,
          ),
        ],
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: onSkip,
            child: Text(last ? 'Sonucu gör' : 'Sıradaki', style: t.labelLarge),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, String who, String verdict, int points) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final ok = points > 0;
    return Row(
      children: [
        Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
            size: 18, color: ok ? p.green : p.red),
        const SizedBox(width: 10),
        Expanded(
          child: Text.rich(TextSpan(children: [
            TextSpan(text: who, style: t.titleMedium),
            TextSpan(text: '  $verdict', style: t.bodyMedium),
          ])),
        ),
        Text(
          ok ? '+$points' : '0',
          style: AppType.serif(size: 22, color: ok ? p.green : p.inkFaint, weight: FontWeight.w500)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}
