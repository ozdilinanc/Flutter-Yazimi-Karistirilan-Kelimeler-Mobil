import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/spelling_rule_model.dart';
import '../components/ui.dart';

/// Reads a rule like a short page from a style guide.
/// With [onStart] it ends in a "start exercises" button (lesson mode).
class RulePage extends StatelessWidget {
  final SpellingRuleModel rule;
  final VoidCallback? onStart;
  final String? eyebrow;

  const RulePage({super.key, required this.rule, this.onStart, this.eyebrow});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Eyebrow(eyebrow ?? 'Kural'),
                  const SizedBox(height: 10),
                  Text(rule.title,
                      style: AppType.serif(size: 30, color: p.ink, height: 1.2)),
                  const SizedBox(height: 16),
                  Text(rule.summary, style: t.bodyLarge),
                  if (rule.formula.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                      decoration: BoxDecoration(
                        color: p.sunken,
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                        border: Border(left: BorderSide(color: p.red, width: 3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Eyebrow('Kolay yolu', color: p.red),
                          const SizedBox(height: 6),
                          Text(rule.formula, style: t.bodyLarge),
                        ],
                      ),
                    ),
                  ],
                  if (rule.tip != null && rule.tip!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(rule.tip!, style: t.bodyMedium),
                  ],
                  if (rule.examples.isNotEmpty) ...[
                    const SizedBox(height: 32),
                    const Eyebrow('Örnekler'),
                    const SizedBox(height: 4),
                    for (final e in rule.examples) _Example(e),
                  ],
                ],
              ),
            ),
            if (onStart != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: FilledButton(
                  onPressed: onStart,
                  child: Text('Alıştırmaya başla · ${rule.exercises.length} cümle'),
                ),
              ),
          ],
        ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Icon(
              e.isCorrect ? Icons.check_rounded : Icons.close_rounded,
              size: 18,
              color: e.isCorrect ? p.green : p.red,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.sentence,
                  style: AppType.serif(
                    size: 19,
                    color: e.isCorrect ? p.ink : p.inkMuted,
                    height: 1.4,
                    decoration: e.isCorrect ? null : TextDecoration.lineThrough,
                    decorationColor: p.red,
                  ),
                ),
                if (!e.isCorrect && e.correction != null) ...[
                  const SizedBox(height: 4),
                  Text(e.correction!,
                      style: AppType.serif(size: 19, color: p.ink, height: 1.4)),
                ],
                if (e.explanation.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(e.explanation, style: t.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
