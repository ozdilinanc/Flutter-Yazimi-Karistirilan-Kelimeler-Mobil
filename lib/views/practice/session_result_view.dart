import 'package:flutter/material.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/practice.dart';
import '../../viewmodels/practice_session_viewmodel.dart';
import '../components/ui.dart';

/// End of a session: score, a plain verdict and the words to look at again.
class SessionResultView extends StatelessWidget {
  final SessionOutcome outcome;
  final String? title;
  final String? highlight;
  final bool showRetry;
  final VoidCallback onDone;
  final VoidCallback onRetry;

  const SessionResultView({
    super.key,
    required this.outcome,
    required this.onDone,
    required this.onRetry,
    this.title,
    this.highlight,
    this.showRetry = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final o = outcome;
    final isLesson = o.kind == SessionKind.lesson;
    final needed = (o.total * PracticeSessionViewModel.passMark).ceil();
    final perfect = o.correct == o.total;

    final (headline, body) = switch (o.kind) {
      SessionKind.lesson when o.passed && perfect =>
        ('Kusursuz', 'Bu dersteki her şeyi doğru yazdın.'),
      SessionKind.lesson when o.passed =>
        ('Ders tamamlandı', 'Sıradaki ders açıldı. Kaçırdıklarına aşağıdan bir göz at.'),
      SessionKind.lesson => (
          'Biraz daha pratik',
          'Dersi geçmek için $needed doğru gerekiyor. Kaçırdıklarına bakıp tekrar dene.'
        ),
      SessionKind.daily => ('Bugünkü tekrar bitti', 'Yarın yeni kelimelerle devam.'),
      SessionKind.review when perfect =>
        ('Liste temizlendi', 'Doğru bildiğin kelimeler tekrar listesinden çıktı.'),
      SessionKind.review =>
        ('Tekrar bitti', 'Doğru bildiklerin listeden çıktı, kaçırdıkların kaldı.'),
      _ => ('Tur bitti', perfect ? 'Hepsi doğru.' : 'Kaçırdıklarına aşağıdan bak.'),
    };

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
            children: [
              if (o.passed && (isLesson || perfect))
                const Center(child: Illustration('lesson_done', size: 140)),
              if (title != null) ...[
                const SizedBox(height: 8),
                Center(child: Eyebrow(title!)),
              ],
              const SizedBox(height: 12),
              Center(
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '${o.correct}',
                      style: AppType.serif(size: 64, color: p.ink, weight: FontWeight.w500),
                    ),
                    TextSpan(
                      text: ' / ${o.total}',
                      style: AppType.serif(size: 32, color: p.inkFaint),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 8),
              Center(child: Text(headline, style: t.titleLarge)),
              const SizedBox(height: 6),
              Text(body, style: t.bodyMedium, textAlign: TextAlign.center),
              if (highlight != null) ...[
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    highlight!,
                    style: t.titleMedium!.copyWith(
                      color: highlight!.startsWith('Yeni rekor') ? p.green : p.inkMuted,
                    ),
                  ),
                ),
              ],
              if (o.missedWords.isNotEmpty) ...[
                const SizedBox(height: 36),
                const Eyebrow('Gözden geçir'),
                const SizedBox(height: 10),
                PaperCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < o.missedWords.length; i++) ...[
                        if (i > 0) const Divider(indent: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Expanded(
                                child: Text(o.missedWords[i].correct,
                                    style: AppType.serif(size: 20, color: p.ink)),
                              ),
                              Text(
                                o.missedWords[i].primaryWrong,
                                style: t.bodyMedium!.copyWith(
                                  color: p.inkFaint,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: p.red,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text('Bu kelimeler tekrar listene eklendi.', style: t.bodySmall),
              ],
              if (o.missedSentences.isNotEmpty) ...[
                const SizedBox(height: 36),
                const Eyebrow('Doğru yazılışları'),
                const SizedBox(height: 10),
                PaperCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var i = 0; i < o.missedSentences.length; i++) ...[
                        if (i > 0) const Divider(indent: 20),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          child: SizedBox(
                            width: double.infinity,
                            child: Text(o.missedSentences[i],
                                style: AppType.serif(size: 17, color: p.ink, height: 1.4)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: (isLesson && !o.passed) || showRetry
              ? Column(
                  children: [
                    FilledButton(onPressed: onRetry, child: const Text('Tekrar dene')),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: onDone,
                      child: Text(isLesson ? 'Sonra' : 'Bitti'),
                    ),
                  ],
                )
              : FilledButton(
                  onPressed: onDone,
                  child: Text(isLesson ? 'Devam et' : 'Bitti'),
                ),
        ),
      ],
    );
  }
}
