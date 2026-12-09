import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/palette.dart';
import '../../data/models/curriculum.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../components/ui.dart';
import 'lesson_launcher.dart';

/// The learning path: units, each a short run of lessons on one line.
class LearnPage extends StatefulWidget {
  const LearnPage({super.key});

  @override
  State<LearnPage> createState() => _LearnPageState();
}

class _LearnPageState extends State<LearnPage> {
  final _currentKey = GlobalKey();
  bool _scrolled = false;

  void _scrollToCurrentOnce() {
    if (_scrolled) return;
    _scrolled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _currentKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.3, duration: const Duration(milliseconds: 300));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LearnViewModel>();
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    if (!vm.loaded) return const SizedBox.shrink();
    _scrollToCurrentOnce();

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
            sliver: SliverList.list(children: [
              Text('Öğren', style: t.headlineMedium),
              const SizedBox(height: 6),
              Text(
                '${vm.doneCount} / ${vm.lessonCount} ders · ${vm.learnedWordCount} kelime öğrenildi',
                style: t.bodyMedium,
              ),
              const SizedBox(height: 14),
              ThinProgress(
                value: vm.lessonCount == 0 ? 0 : vm.doneCount / vm.lessonCount,
              ),
              const SizedBox(height: 12),
            ]),
          ),
          for (final unit in vm.units) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
              sliver: SliverToBoxAdapter(child: _UnitHeader(unit: unit, vm: vm)),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList.builder(
                itemCount: unit.lessons.length,
                itemBuilder: (context, i) {
                  final lesson = unit.lessons[i];
                  final state = vm.stateOf(lesson);
                  return _LessonRow(
                    key: state == LessonState.current ? _currentKey : null,
                    lesson: lesson,
                    unit: unit,
                    state: state,
                    isFirst: i == 0,
                    isLast: i == unit.lessons.length - 1,
                  );
                },
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 40),
              child: Text(
                'Yol, yeni kelimeler eklendikçe uzayacak.',
                style: t.bodySmall!.copyWith(color: p.inkFaint),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnitHeader extends StatelessWidget {
  final Unit unit;
  final LearnViewModel vm;
  const _UnitHeader({required this.unit, required this.vm});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final done = vm.doneInUnit(unit);
    final all = unit.lessons.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Eyebrow('Bölüm ${unit.number}'),
            const Spacer(),
            Text(done == all ? 'Tamamlandı' : '$done/$all', style: t.bodySmall),
          ],
        ),
        const SizedBox(height: 6),
        Text(unit.title, style: t.titleLarge),
        if (unit.description.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(unit.description, style: t.bodyMedium),
        ],
      ],
    );
  }
}

class _LessonRow extends StatelessWidget {
  final Lesson lesson;
  final Unit unit;
  final LessonState state;
  final bool isFirst;
  final bool isLast;

  const _LessonRow({
    super.key,
    required this.lesson,
    required this.unit,
    required this.state,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final isCurrent = state == LessonState.current;
    final isLocked = state == LessonState.locked;
    final isRule = lesson.kind == LessonKind.rule;

    final subtitle = switch (state) {
      LessonState.done when !isRule =>
        lesson.words.take(4).map((w) => w.correct.toLowerCase()).join(', '),
      _ => isRule ? 'Kural · ${lesson.rule!.exercises.length} cümle' : '${lesson.words.length} kelime',
    };

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          lessonName(lesson, unit),
          style: t.titleMedium!.copyWith(color: isLocked ? p.inkFaint : p.ink),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: t.bodySmall!.copyWith(color: isLocked ? p.inkFaint : p.inkMuted),
        ),
      ],
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Rail
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: isFirst ? Colors.transparent : p.hairline,
                  ),
                ),
                _Node(state: state),
                Expanded(
                  child: Container(
                    width: 1.5,
                    color: isLast ? Colors.transparent : p.hairline,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: isCurrent
                  ? PaperCard(
                      color: p.bold ? p.tint(0) : null,
                      borderColor: p.ink,
                      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                      onTap: () => startLesson(context, lesson),
                      child: Row(
                        children: [
                          Expanded(child: content),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              color: p.ink,
                              borderRadius: BorderRadius.circular(AppTheme.radius),
                            ),
                            child: Text('Başla',
                                style: t.labelLarge!.copyWith(color: p.onInk, fontSize: 14)),
                          ),
                        ],
                      ),
                    )
                  : InkWell(
                      borderRadius: BorderRadius.circular(AppTheme.radius),
                      onTap: () {
                        if (isLocked) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(const SnackBar(
                              content: Text('Bu ders, öncekileri bitirince açılır.'),
                              duration: Duration(seconds: 2),
                            ));
                        } else {
                          startLesson(context, lesson);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
                        child: content,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Node extends StatelessWidget {
  final LessonState state;
  const _Node({required this.state});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return switch (state) {
      LessonState.done => Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: p.ink, shape: BoxShape.circle),
          child: Icon(Icons.check_rounded, size: 14, color: p.onInk),
        ),
      LessonState.current => Container(
          width: 22,
          height: 22,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.paper,
            border: Border.all(color: p.red, width: 2),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: p.red, shape: BoxShape.circle),
          ),
        ),
      LessonState.locked => Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: p.paper,
            border: Border.all(color: p.hairline, width: 1.5),
          ),
        ),
    };
  }
}
