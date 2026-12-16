import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/practice.dart';
import '../components/ui.dart';

/// One question and its options. [selected] is null until answered; after
/// that the right option is revealed. Shared by practice and the race.
class QuestionView extends StatelessWidget {
  final PracticeQuestion question;
  final int? selected;
  final ValueChanged<int> onAnswer;

  const QuestionView({
    super.key,
    required this.question,
    required this.selected,
    required this.onAnswer,
  });

  PracticeQuestion get q => question;
  bool get answered => selected != null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Eyebrow(q.prompt),
        const SizedBox(height: 20),
        if (q.kind == QuestionKind.choice || q.kind == QuestionKind.findWrong)
          ..._choiceOptions(context)
        else
          ..._judgeBody(context),
      ],
    );
  }

  List<Widget> _choiceOptions(BuildContext context) {
    final compact = q.options.length > 2;
    return [
      for (var i = 0; i < q.options.length; i++) ...[
        if (i > 0) SizedBox(height: compact ? 10 : 12),
        OptionCard(
          text: q.options[i],
          serifSize: compact ? 22 : 28,
          compact: compact,
          state: stateFor(i),
          onTap: () => onAnswer(i),
        ),
      ],
    ];
  }

  List<Widget> _judgeBody(BuildContext context) {
    final p = Palette.of(context);
    final isSentence = q.kind == QuestionKind.sentence;
    final wrongShown = answered && q.correctIndex == 1;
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
            child: OptionCard(
              text: 'Doğru',
              state: stateFor(0),
              onTap: () => onAnswer(0),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OptionCard(
              text: 'Yanlış',
              state: stateFor(1),
              onTap: () => onAnswer(1),
            ),
          ),
        ],
      ),
    ];
  }

  OptionState stateFor(int i) {
    if (!answered) return OptionState.idle;
    if (i == q.correctIndex) {
      return selected == i ? OptionState.correct : OptionState.reveal;
    }
    return selected == i ? OptionState.wrong : OptionState.dimmed;
  }
}

enum OptionState { idle, correct, wrong, reveal, dimmed }

class OptionCard extends StatelessWidget {
  final String text;
  final OptionState state;
  final VoidCallback onTap;

  /// When set, the label is shown in the serif at this size (a spelling).
  final double? serifSize;
  final bool compact;

  const OptionCard({
    super.key,
    required this.text,
    required this.state,
    required this.onTap,
    this.serifSize,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final (bg, border, fg, icon) = switch (state) {
      OptionState.idle => (p.surface, p.hairline, p.ink, null),
      OptionState.correct => (p.greenSoft, p.green, p.ink, Icons.check_rounded),
      OptionState.reveal => (p.surface, p.green, p.ink, Icons.check_rounded),
      OptionState.wrong => (p.redSoft, p.red, p.ink, Icons.close_rounded),
      OptionState.dimmed => (p.surface, p.hairline, p.inkFaint, null),
    };
    final style = serifSize != null
        ? AppType.serif(
            size: serifSize!,
            color: fg,
            decoration:
                state == OptionState.wrong ? TextDecoration.lineThrough : null,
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
          width: (state == OptionState.idle || state == OptionState.dimmed ? 1 : 1.6) *
              (p.bold ? 1.6 : 1),
        ),
        boxShadow: p.bold && state != OptionState.dimmed
            ? [BoxShadow(color: p.ink, offset: const Offset(3, 4))]
            : null,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTheme.radius),
          onTap: state == OptionState.idle ? onTap : null,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 20,
              vertical: serifSize != null ? (compact ? 15 : 22) : 18,
            ),
            child: Row(
              mainAxisAlignment: serifSize != null
                  ? MainAxisAlignment.start
                  : MainAxisAlignment.center,
              children: [
                // A spelling takes the whole row (the mark sits at the end);
                // a short label stays centred. Flexible plus Spacer would
                // split the free width in half and wrap long words.
                if (serifSize != null)
                  Expanded(child: Text(text, style: style))
                else
                  Flexible(child: Text(text, style: style)),
                if (icon != null) ...[
                  const SizedBox(width: 8),
                  Icon(
                    icon,
                    size: 22,
                    color: state == OptionState.wrong ? p.red : p.green,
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

