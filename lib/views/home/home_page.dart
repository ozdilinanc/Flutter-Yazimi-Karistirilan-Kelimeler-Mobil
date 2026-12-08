import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/practice.dart';
import '../../data/models/word_model.dart';
import '../../data/repositories/practice_builder.dart';
import '../../data/repositories/word_repository.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../components/ui.dart';
import '../dictionary/word_detail_bottom_sheet.dart';
import '../learn/lesson_launcher.dart';
import '../practice/practice_page.dart';
import '../progress/progress_page.dart';
import '../quiz/time_attack_page.dart';
import '../settings/settings_page.dart';

/// "Bugün": where you left off, today's word, and quick practice.
class HomePage extends StatefulWidget {
  final ValueChanged<int>? onNavigateTab;
  const HomePage({super.key, this.onNavigateTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  WordModel? _wordOfDay;

  @override
  void initState() {
    super.initState();
    _pickWordOfDay();
  }

  /// Same word all day, a different one tomorrow.
  Future<void> _pickWordOfDay() async {
    final words = await context.read<WordRepository>().getAllWords();
    final candidates = words.where((w) => w.tip.isNotEmpty && w.meaning.isNotEmpty).toList();
    if (candidates.isEmpty) return;
    final now = DateTime.now();
    final day = DateTime(now.year, now.month, now.day).difference(DateTime(2026)).inDays;
    final index = (day * 7919).abs() % candidates.length;
    if (mounted) setState(() => _wordOfDay = candidates[index]);
  }

  Future<void> _run(SessionKind kind, QuestionSource source, String title) async {
    await PracticePage.open(context, kind: kind, source: source, title: title);
    if (!mounted) return;
    await context.read<StatsViewModel>().loadStats();
    if (!mounted) return;
    await context.read<LearnViewModel>().load();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final stats = context.watch<StatsViewModel>().stats;
    final learn = context.watch<LearnViewModel>();
    final builder = context.read<PracticeBuilder>();
    final mistakes = stats.mistakeCounts.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
        children: [
          // Header
          Row(
            children: [
              Expanded(child: Eyebrow(_dateLabel(DateTime.now()))),
              IconButton(
                tooltip: 'İlerleme',
                icon: const Icon(Icons.bar_chart_rounded),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const ProgressPage())),
              ),
              IconButton(
                tooltip: 'Ayarlar',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const SettingsPage())),
              ),
            ],
          ),
          Text(_greeting(DateTime.now()), style: t.headlineMedium),
          const SizedBox(height: 6),
          Text(_streakLine(stats.effectiveStreak, stats.lastActiveDate), style: t.bodyMedium),
          const SizedBox(height: 24),

          // Where you left off
          if (learn.loaded) _ContinueCard(learn: learn),
          const SizedBox(height: 32),

          // Word of the day
          if (_wordOfDay != null) ...[
            const Eyebrow('Günün kelimesi'),
            const SizedBox(height: 10),
            _WordOfDayCard(word: _wordOfDay!),
            const SizedBox(height: 32),
          ],

          // Practice
          const Eyebrow('Pratik'),
          const SizedBox(height: 10),
          RowGroup(children: [
            RowTile(
              leading: const _RowIcon(Icons.replay_rounded),
              title: 'Günlük tekrar',
              subtitle: '10 soru, öğrendiklerinden karışık',
              onTap: () => _run(SessionKind.daily, builder.daily, 'Günlük tekrar'),
            ),
            RowTile(
              leading: const _RowIcon(Icons.edit_note_rounded),
              title: 'Hata listem',
              subtitle: mistakes == 0
                  ? 'Yanlış yaptığın kelimeler burada birikir'
                  : 'Yanlış yaptığın kelimeler',
              trailing: mistakes == 0 ? null : '$mistakes',
              onTap: () => _run(SessionKind.review, builder.review, 'Hata listem'),
            ),
            RowTile(
              leading: const _RowIcon(Icons.compare_arrows_rounded),
              title: 'Hangisi doğru?',
              subtitle: 'İki yazımdan doğrusunu seç',
              onTap: () => _run(SessionKind.quickChoice,
                  () => builder.quick(QuestionKind.choice), 'Hangisi doğru?'),
            ),
            RowTile(
              leading: const _RowIcon(Icons.rule_rounded),
              title: 'Doğru mu, yanlış mı?',
              subtitle: 'Tek yazıma karar ver',
              onTap: () => _run(SessionKind.quickJudge,
                  () => builder.quick(QuestionKind.judge), 'Doğru mu, yanlış mı?'),
            ),
            RowTile(
              leading: const _RowIcon(Icons.timer_outlined),
              title: '60 saniye',
              subtitle: 'Süre bitmeden kaç tane bilirsin?',
              onTap: () async {
                await Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const TimeAttackPage()));
                if (context.mounted) context.read<StatsViewModel>().loadStats();
              },
            ),
          ]),
        ],
      ),
    );
  }

  static const _months = [
    'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
    'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
  ];
  static const _days = [
    'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
  ];

  static String _dateLabel(DateTime d) =>
      '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

  static String _greeting(DateTime d) {
    final h = d.hour;
    if (h < 5) return 'İyi geceler';
    if (h < 12) return 'Günaydın';
    if (h < 18) return 'İyi günler';
    return 'İyi akşamlar';
  }

  static String _streakLine(int streak, String? lastActive) {
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final doneToday = lastActive == today;
    if (streak >= 2 && doneToday) return '$streak gündür her gün çalışıyorsun.';
    if (streak >= 2) return '$streak günlük serin var. Bugün de birkaç dakika ayır.';
    if (doneToday) return 'Bugünlük çalışmanı yaptın.';
    return 'Bugün birkaç dakika ayırmaya ne dersin?';
  }
}

class _ContinueCard extends StatelessWidget {
  final LearnViewModel learn;
  const _ContinueCard({required this.learn});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final next = learn.nextLesson;
    if (next == null) {
      return PaperCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Eyebrow('Öğrenme yolu'),
            const SizedBox(height: 8),
            Text('Yolun sonuna geldin', style: t.titleLarge),
            const SizedBox(height: 4),
            Text('Bütün dersleri bitirdin. Günlük tekrarla tazede tut.', style: t.bodyMedium),
          ],
        ),
      );
    }
    final unit = learn.unitOf(next)!;
    final done = learn.doneInUnit(unit);
    final started = learn.doneCount > 0;
    return PaperCard(
      onTap: () => startLesson(context, next),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Eyebrow(started ? 'Kaldığın yer' : 'Buradan başla'),
          const SizedBox(height: 10),
          Text(unit.title, style: t.titleLarge),
          const SizedBox(height: 4),
          Text('Bölüm ${unit.number} · ${lessonName(next, unit)}', style: t.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: ThinProgress(value: done / unit.lessons.length)),
              const SizedBox(width: 12),
              Text('$done/${unit.lessons.length}', style: t.bodySmall),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => startLesson(context, next),
            child: Text(started ? 'Devam et' : 'İlk derse başla'),
          ),
        ],
      ),
    );
  }
}

class _WordOfDayCard extends StatelessWidget {
  final WordModel word;
  const _WordOfDayCard({required this.word});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return PaperCard(
      onTap: () => WordDetailBottomSheet.show(context, word),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(word.correct, style: AppType.serif(size: 36, color: p.ink)),
          const SizedBox(height: 4),
          Text(
            word.primaryWrong,
            style: AppType.serif(
              size: 18,
              color: p.inkFaint,
              decoration: TextDecoration.lineThrough,
              decorationColor: p.red,
            ),
          ),
          const SizedBox(height: 14),
          Text(word.meaning, style: t.bodyMedium),
          const SizedBox(height: 14),
          Divider(color: p.hairline),
          const SizedBox(height: 14),
          Text(word.tip, style: t.bodyMedium!.copyWith(color: p.ink)),
        ],
      ),
    );
  }
}

class _RowIcon extends StatelessWidget {
  final IconData icon;
  const _RowIcon(this.icon);

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: p.sunken,
        borderRadius: BorderRadius.circular(AppTheme.radius - 4),
      ),
      child: Icon(icon, size: 20, color: p.ink),
    );
  }
}
