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
                  if (rule.decision != null) ...[
                    const SizedBox(height: 32),
                    _DecisionTest(rule.decision!),
                  ] else if (rule.formula.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _Margin(
                      label: 'Kolay yolu',
                      color: p.red,
                      child: Text(rule.formula,
                          style: AppType.serif(
                              size: 18, color: p.ink, height: 1.5, weight: FontWeight.w400)),
                    ),
                  ],
                  if (rule.table != null) ...[
                    const SizedBox(height: 32),
                    const Eyebrow('Yan yana'),
                    const SizedBox(height: 10),
                    _SideBySide(rule.table!),
                  ],
                  if (rule.tip != null && rule.tip!.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    _Margin(
                      label: 'Dikkat',
                      color: p.inkMuted,
                      child: Text(rule.tip!, style: t.bodyMedium!.copyWith(height: 1.55)),
                    ),
                  ],
                  if (rule.examples.isNotEmpty) ...[
                    const SizedBox(height: 36),
                    const Eyebrow('Örnek cümleler'),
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

/// A yes/no question that decides the spelling. Pick an answer, read the
/// result; nothing is scored.
class _DecisionTest extends StatefulWidget {
  final RuleDecision decision;
  const _DecisionTest(this.decision);

  @override
  State<_DecisionTest> createState() => _DecisionTestState();
}

class _DecisionTestState extends State<_DecisionTest> {
  bool? _answer; // null = not chosen yet

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final d = widget.decision;
    final outcome = _answer == null ? null : (_answer! ? d.yes : d.no);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Eyebrow('Hızlı test'),
        const SizedBox(height: 12),
        Text(d.question, style: AppType.serif(size: 22, color: p.ink, height: 1.3)),
        if (d.sample != null) ...[
          const SizedBox(height: 10),
          Text(d.sample!,
              style: AppType.serif(
                  size: 17, color: p.inkMuted, height: 1.4, style: FontStyle.italic)),
        ],
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _AnswerButton('Evet', _answer == true, () => setState(() => _answer = true))),
            const SizedBox(width: 10),
            Expanded(child: _AnswerButton('Hayır', _answer == false, () => setState(() => _answer = false))),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: outcome == null
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Text('Birini seç, sonucu gör.', style: t.bodySmall),
                )
              : Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: _Margin(
                    label: 'Sonuç',
                    color: p.green,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(outcome.title, style: AppType.serif(size: 22, color: p.ink)),
                        if (outcome.note.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(outcome.note, style: t.bodyMedium!.copyWith(height: 1.5)),
                        ],
                        if (outcome.example.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text(outcome.example,
                              style: AppType.serif(size: 17, color: p.ink, height: 1.4)),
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

class _AnswerButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _AnswerButton(this.label, this.selected, this.onTap);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Material(
      color: selected ? p.ink : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? p.ink : p.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Center(
            child: Text(
              label,
              style: Theme.of(context)
                  .textTheme
                  .labelLarge!
                  .copyWith(color: selected ? p.onInk : p.ink),
            ),
          ),
        ),
      ),
    );
  }
}

/// Two columns of examples, e.g. "Ayrı" next to "Bitişik".
class _SideBySide extends StatelessWidget {
  final RuleTable table;
  const _SideBySide(this.table);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final rightIsWrong = table.right == 'Yanlış';

    Widget head(String text, {bool border = false}) => Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: p.sunken,
            border: Border(left: border ? BorderSide(color: p.hairline) : BorderSide.none),
          ),
          child: Eyebrow(text),
        );

    Widget cell(String text, {bool border = false, bool wrong = false}) => Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: p.hairline),
              left: border ? BorderSide(color: p.hairline) : BorderSide.none,
            ),
          ),
          child: Text(
            text,
            style: AppType.serif(
              size: 17,
              color: wrong ? p.inkFaint : p.ink,
              height: 1.3,
              weight: FontWeight.w400,
              decoration: wrong && text.isNotEmpty ? TextDecoration.lineThrough : null,
              decorationColor: p.red,
            ),
          ),
        );

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border.all(color: p.hairline),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Table(
          columnWidths: const {0: FlexColumnWidth(), 1: FlexColumnWidth()},
          children: [
            TableRow(children: [head(table.left), head(table.right, border: true)]),
            for (final (l, r) in table.rows)
              TableRow(children: [
                cell(l),
                cell(r, border: true, wrong: rightIsWrong),
              ]),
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
