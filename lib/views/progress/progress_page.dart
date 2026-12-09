import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/user_stats_model.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../components/ui.dart';

/// Plain numbers about how it is going. No badges, no points.
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final s = context.watch<StatsViewModel>().stats;
    final learn = context.watch<LearnViewModel>();
    final accuracy = s.totalSolved == 0 ? null : (s.overallAccuracy).round();

    return Scaffold(
      appBar: AppBar(title: const Text('İlerleme')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Row(
            children: [
              Expanded(child: _Stat(value: '${learn.learnedWordCount}', label: 'kelime öğrenildi')),
              const SizedBox(width: 12),
              Expanded(child: _Stat(value: '${learn.doneCount}', label: 'ders bitti')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                  child: _Stat(value: accuracy == null ? '–' : '%$accuracy', label: 'doğruluk')),
              const SizedBox(width: 12),
              Expanded(child: _Stat(value: '${s.totalSolved}', label: 'soru cevaplandı')),
            ],
          ),
          const SizedBox(height: 32),
          const Eyebrow('Son 7 gün'),
          const SizedBox(height: 12),
          PaperCard(child: _Week(stats: s)),
          const SizedBox(height: 12),
          Text(
            s.effectiveStreak > 0
                ? 'Şu anki serin ${s.effectiveStreak} gün. En uzun serin ${s.bestStreakDays} gün.'
                : s.bestStreakDays > 0
                    ? 'En uzun serin ${s.bestStreakDays} gün. Bugün yeniden başlayabilirsin.'
                    : 'Her gün biraz çalıştığında burada görürsün.',
            style: t.bodyMedium,
          ),
          if (s.mistakeCounts.isNotEmpty) ...[
            const SizedBox(height: 32),
            const Eyebrow('En çok zorlandıkların'),
            const SizedBox(height: 10),
            PaperCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, e) in context
                      .watch<StatsViewModel>()
                      .mistakeWords
                      .take(5)
                      .indexed) ...[
                    if (i > 0) const Divider(indent: 20),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(e.word.correct,
                                style: AppType.serif(size: 19, color: p.ink)),
                          ),
                          Text('${e.count} kez', style: t.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return PaperCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppType.serif(size: 32, color: p.ink)),
          const SizedBox(height: 2),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Week extends StatelessWidget {
  final UserStatsModel stats;
  const _Week({required this.stats});

  static const _letters = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final today = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final d in days)
          Column(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: stats.wasActiveOn(d) ? p.ink : Colors.transparent,
                  border: Border.all(
                    color: stats.wasActiveOn(d)
                        ? p.ink
                        : (d.day == today.day ? p.inkMuted : p.hairline),
                    width: 1.5,
                  ),
                ),
                child: stats.wasActiveOn(d)
                    ? Icon(Icons.check_rounded, size: 16, color: p.onInk)
                    : null,
              ),
              const SizedBox(height: 6),
              Text(
                _letters[d.weekday - 1],
                style: t.bodySmall!.copyWith(
                  color: d.day == today.day ? p.ink : p.inkMuted,
                  fontWeight: d.day == today.day ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
      ],
    );
  }
}
