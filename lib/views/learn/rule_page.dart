import 'package:flutter/material.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/spelling_rule_model.dart';
import '../components/ui.dart';

/// "hala → hâlâ": the memorable wrong/right pair of a rule.
class RulePair extends StatelessWidget {
  final String wrong;
  final String right;
  final double size;
  const RulePair({super.key, required this.wrong, required this.right, this.size = 17});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Text.rich(
      TextSpan(children: [
        TextSpan(
          text: wrong,
          style: AppType.serif(
            size: size,
            color: p.inkFaint,
            decoration: TextDecoration.lineThrough,
            decorationColor: p.red,
          ),
        ),
        TextSpan(
          text: '  →  ',
          style: AppType.serif(size: size, color: p.red, weight: FontWeight.w400),
        ),
        TextSpan(text: right, style: AppType.serif(size: size, color: p.ink)),
      ]),
    );
  }
}

/// Reads a rule like a short article: the pair up front, the rule in plain
/// words, a quick way to decide, then examples.
///
/// With [onStart] the page ends in a button that opens the exercises.
class RulePage extends StatelessWidget {
  final SpellingRuleModel rule;
  final VoidCallback? onStart;
  final String? eyebrow;
  final String startLabel;

  const RulePage({
    super.key,
    required this.rule,
    this.onStart,
    this.eyebrow,
    this.startLabel = 'Alıştırmaya başla',
  });

  /// Rough reading time, never below one minute.
  int get _minutes {
    final text = [
      rule.summary,
      rule.formula,
      rule.tip ?? '',
      for (final e in rule.examples) '${e.sentence} ${e.explanation}',
    ].join(' ');
    final words = text.split(RegExp(r'\s+')).length;
    return (words / 140).ceil().clamp(1, 9);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final hasPair = rule.pairWrong != null && rule.pairRight != null;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 32),
                children: [
                  Eyebrow('${eyebrow ?? 'Kural'} · $_minutes dk okuma'),
                  const SizedBox(height: 14),
                  Text(rule.title,
                      style: AppType.serif(size: 32, color: p.ink, height: 1.18)),
                  if (hasPair) ...[
                    const SizedBox(height: 18),
                    RulePair(wrong: rule.pairWrong!, right: rule.pairRight!, size: 20),
                  ],
                  const SizedBox(height: 22),
                  Divider(color: p.hairline, height: 1),
                  const SizedBox(height: 22),
                  Text(rule.summary, style: t.bodyLarge!.copyWith(fontSize: 17, height: 1.6)),
                  if (rule.formula.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _Margin(
                      label: 'Kolay yolu',
                      color: p.red,
                      child: Text(rule.formula,
                          style: AppType.serif(
                              size: 18, color: p.ink, height: 1.5, weight: FontWeight.w400)),
                    ),
                  ],
                  if (rule.tip != null && rule.tip!.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    _Margin(
                      label: 'Dikkat',
                      color: p.inkMuted,
                      child: Text(rule.tip!, style: t.bodyMedium!.copyWith(height: 1.55)),
                    ),
                  ],
                  if (rule.examples.isNotEmpty) ...[
                    const SizedBox(height: 36),
                    const Eyebrow('Örnekler'),
                    const SizedBox(height: 6),
                    for (var i = 0; i < rule.examples.length; i++) ...[
                      if (i > 0) Divider(color: p.hairline, height: 1),
                      _Example(rule.examples[i]),
                    ],
                  ],
                ],
              ),
            ),
            if (onStart != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: FilledButton(
                  onPressed: onStart,
                  child: Text('$startLabel · ${rule.exercises.length} cümle'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A passage set off by a thin coloured rule and a small label, like a
/// margin note in a printed grammar. No box.
class _Margin extends StatelessWidget {
  final String label;
  final Color color;
  final Widget child;
  const _Margin({required this.label, required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(width: 2, color: color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(label, color: color),
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Example extends StatelessWidget {
  final RuleExample e;
  const _Example(this.e);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final wrong = !e.isCorrect;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (wrong) ...[
            Text(
              e.sentence,
              style: AppType.serif(
                size: 18,
                color: p.inkFaint,
                height: 1.4,
                decoration: TextDecoration.lineThrough,
                decorationColor: p.red,
              ),
            ),
            if (e.correction != null) ...[
              const SizedBox(height: 6),
              Text(e.correction!, style: AppType.serif(size: 20, color: p.ink, height: 1.4)),
            ],
          ] else
            Text(e.sentence, style: AppType.serif(size: 20, color: p.ink, height: 1.4)),
          if (e.explanation.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(e.explanation, style: t.bodySmall!.copyWith(height: 1.5)),
          ],
        ],
      ),
    );
  }
}
