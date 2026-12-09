import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/sound/sound_service.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/practice.dart';
import '../../data/repositories/curriculum_repository.dart';
import '../../data/repositories/stats_repository.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../components/ui.dart';
import 'session_result_view.dart';

/// Builds the questions for a session. Called again on "Tekrar dene".
typedef QuestionSource = Future<List<PracticeQuestion>> Function();

/// Replaces the standard end-of-session screen (the friend quiz has its own).
typedef ResultBuilder = Widget Function(
    BuildContext context, SessionOutcome outcome, VoidCallback onDone);

/// The one screen every kind of practice runs in.
class PracticePage extends StatefulWidget {
  final SessionKind kind;
  final QuestionSource source;
  final String? lessonId;
  final String? title;
  final ResultBuilder? resultBuilder;

  const PracticePage({
    super.key,
    required this.kind,
    required this.source,
    this.lessonId,
    this.title,
    this.resultBuilder,
  });

  /// Pushes a session and returns its outcome (null if the user left early).
  static Future<SessionOutcome?> open(
    BuildContext context, {
    required SessionKind kind,
    required QuestionSource source,
    String? lessonId,
    String? title,
    ResultBuilder? resultBuilder,
  }) {
    return Navigator.of(context).push<SessionOutcome>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PracticePage(
          kind: kind,
          source: source,
          lessonId: lessonId,
          title: title,
          resultBuilder: resultBuilder,
        ),
      ),
    );
  }

  @override
  State<PracticePage> createState() => _PracticePageState();
}

class _PracticePageState extends State<PracticePage> {
  PracticeSessionViewModel? _vm;
  bool _empty = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final questions = await widget.source();
    if (!mounted) return;
    setState(() {
      _empty = questions.isEmpty;
      _vm?.dispose();
      _vm = PracticeSessionViewModel(
        kind: widget.kind,
        questions: questions,
        stats: context.read<StatsRepository>(),
        curriculum: context.read<CurriculumRepository>(),
        lessonId: widget.lessonId,
      );
    });
  }

  @override
  void dispose() {
    _vm?.dispose();
    super.dispose();
  }

  Future<bool> _confirmLeave() async {
    final vm = _vm;
    if (vm == null || vm.outcome != null || (vm.index == 0 && !vm.answered)) {
      return true;
    }
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Çıkmak istiyor musun?'),
        content: const Text('Bu turdaki cevapların kaydedilmeyecek.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Devam et'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Çık', style: TextStyle(color: Palette.of(ctx).red)),
          ),
        ],
      ),
    );
    return leave ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final vm = _vm;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop(_vm?.outcome);
      },
      child: Scaffold(
        body: SafeArea(
          child: vm == null
              ? const SizedBox.shrink()
              : _empty
                  ? _EmptySession(onClose: () => Navigator.pop(context))
                  : ChangeNotifierProvider.value(
                      value: vm,
                      child: Consumer<PracticeSessionViewModel>(
                        builder: (context, vm, _) => vm.outcome != null
                            ? widget.resultBuilder != null
                                ? widget.resultBuilder!(context, vm.outcome!,
                                    () => Navigator.pop(context, vm.outcome))
                                : SessionResultView(
                                outcome: vm.outcome!,
                                title: widget.title,
                                onDone: () =>
                                    Navigator.pop(context, vm.outcome),
                                onRetry: _start,
                              )
                            : _SessionBody(
                                vm: vm,
                                onClose: () => Navigator.maybePop(context),
                              ),
                      ),
                    ),
        ),
      ),
    );
  }
}

class _SessionBody extends StatelessWidget {
  final PracticeSessionViewModel vm;
  final VoidCallback onClose;
  const _SessionBody({required this.vm, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final q = vm.current;
    return Column(
      children: [
        // Top bar
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
          child: Row(
            children: [
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Kapat',
              ),
              const SizedBox(width: 4),
              Expanded(child: ThinProgress(value: vm.progress)),
              const SizedBox(width: 14),
              Text(
                '${vm.index + 1}/${vm.total}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall!
                    .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0.04, 0), end: Offset.zero)
                    .animate(a),
                child: child,
              ),
            ),
            child: SingleChildScrollView(
              key: ValueKey(vm.index),
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Eyebrow(q.prompt),
                  const SizedBox(height: 20),
                  if (q.kind == QuestionKind.choice)
                    ..._choiceOptions(context, q)
                  else
                    ..._judgeBody(context, q),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: Alignment.bottomCenter,
          child: vm.answered
              ? _FeedbackPanel(vm: vm)
              : SizedBox(width: double.infinity, height: 0, child: ColoredBox(color: p.paper)),
        ),
      ],
    );
  }

  void _answer(int i) {
    if (vm.answered) return;
    final ok = i == vm.current.correctIndex;
    ok ? HapticFeedback.selectionClick() : HapticFeedback.mediumImpact();
    SoundService.instance.play(ok);
    vm.answer(i);
  }

  List<Widget> _choiceOptions(BuildContext context, PracticeQuestion q) => [
        for (var i = 0; i < q.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _OptionCard(
            text: q.options[i],
            serifSize: 28,
            state: _stateFor(i, q),
            onTap: () => _answer(i),
          ),
        ],
      ];

  List<Widget> _judgeBody(BuildContext context, PracticeQuestion q) {
    final p = Palette.of(context);
    final isSentence = q.kind == QuestionKind.sentence;
    final wrongShown = vm.answered && q.correctIndex == 1;
    return [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(
          q.shown!,
          textAlign: isSentence ? TextAlign.start : TextAlign.center,
          style: AppType.serif(
            size: isSentence ? 24 : 38,
            weight: FontWeight.w500,
            color: p.ink,
            height: isSentence ? 1.4 : 1.15,
            decoration: wrongShown ? TextDecoration.lineThrough : null,
            decorationColor: p.red,
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _OptionCard(
              text: 'Doğru',
              state: _stateFor(0, q),
              onTap: () => _answer(0),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _OptionCard(
              text: 'Yanlış',
              state: _stateFor(1, q),
              onTap: () => _answer(1),
            ),
          ),
        ],
      ),
    ];
  }

  _OptionState _stateFor(int i, PracticeQuestion q) {
    if (!vm.answered) return _OptionState.idle;
    if (i == q.correctIndex) {
      return vm.selected == i ? _OptionState.correct : _OptionState.reveal;
    }
    return vm.selected == i ? _OptionState.wrong : _OptionState.dimmed;
  }
}

enum _OptionState { idle, correct, wrong, reveal, dimmed }

class _OptionCard extends StatelessWidget {
  final String text;
  final _OptionState state;
  final VoidCallback onTap;

  /// When set, the label is shown in the serif at this size (a spelling).
  final double? serifSize;

  const _OptionCard({
    required this.text,
    required this.state,
    required this.onTap,
    this.serifSize,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, border, fg, icon) = switch (state) {
      _OptionState.idle => (p.surface, p.hairline, p.ink, null),
      _OptionState.correct => (p.greenSoft, p.green, p.ink, Icons.check_rounded),
      _OptionState.reveal => (p.surface, p.green, p.ink, Icons.check_rounded),
      _OptionState.wrong => (p.redSoft, p.red, p.ink, Icons.close_rounded),
      _OptionState.dimmed => (p.surface, p.hairline, p.inkFaint, null),
    };
    final style = serifSize != null
        ? AppType.serif(
            size: serifSize!,
            color: fg,
            decoration:
                state == _OptionState.wrong ? TextDecoration.lineThrough : null,
            decorationColor: p.red,
          )
        : Theme.of(context).textTheme.titleMedium!.copyWith(color: fg);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(
          color: border,
          width: (state == _OptionState.idle || state == _OptionState.dimmed ? 1 : 1.6) *
              (p.bold ? 1.6 : 1),
        ),
        boxShadow: p.bold && state != _OptionState.dimmed
            ? [BoxShadow(color: p.ink, offset: const Offset(3, 4))]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: state == _OptionState.idle ? onTap : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: serifSize != null ? 22 : 18,
            ),
            child: Row(
              mainAxisAlignment: serifSize != null
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                Flexible(child: Text(text, style: style)),
                if (icon != null) ...[
                  if (serifSize != null) const Spacer() else const SizedBox(width: 8),
                  Icon(
                    icon,
                    size: 22,
                    color: state == _OptionState.wrong ? p.red : p.green,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slides up after an answer: verdict, the right spelling and why.
class _FeedbackPanel extends StatelessWidget {
  final PracticeSessionViewModel vm;
  const _FeedbackPanel({required this.vm});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final q = vm.current;
    final ok = vm.lastAnswerCorrect;
    final w = q.word;

    final children = <Widget>[
      Row(
        children: [
          Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded,
              size: 20, color: ok ? p.green : p.red),
          const SizedBox(width: 8),
          Text(
            ok ? 'Doğru' : 'Yanlış',
            style: t.titleMedium!.copyWith(color: ok ? p.green : p.red),
          ),
        ],
      ),
      const SizedBox(height: 12),
    ];

    if (w != null) {
      children.addAll([
        Text(w.correct, style: AppType.serif(size: 24, color: p.ink)),
        if (w.meaning.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(w.meaning, style: t.bodyMedium),
        ],
        if (w.tip.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(w.tip, style: t.bodyMedium!.copyWith(color: p.ink)),
        ],
      ]);
    } else {
      children.addAll([
        if (q.correction != null) ...[
          Text(q.correction!,
              style: AppType.serif(size: 19, color: p.ink, height: 1.4)),
          const SizedBox(height: 10),
        ],
        if (q.explanation != null)
          Text(q.explanation!, style: t.bodyMedium!.copyWith(color: p.ink)),
      ]);
    }

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ...children,
          const SizedBox(height: 20),
          FilledButton(
            onPressed: vm.next,
            child: Text(vm.isLast ? 'Sonucu gör' : 'Devam et'),
          ),
        ],
      ),
    );
  }
}

class _EmptySession extends StatelessWidget {
  final VoidCallback onClose;
  const _EmptySession({required this.onClose});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const Spacer(),
          const Illustration('empty_review', size: 180),
          const SizedBox(height: 24),
          Text('Tekrar edecek kelime yok', style: t.titleLarge),
          const SizedBox(height: 8),
          Text(
            'Yanlış yaptığın kelimeler burada birikir. Şimdilik her şey yolunda.',
            style: t.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          FilledButton(onPressed: onClose, child: const Text('Tamam')),
        ],
      ),
    );
  }
}
