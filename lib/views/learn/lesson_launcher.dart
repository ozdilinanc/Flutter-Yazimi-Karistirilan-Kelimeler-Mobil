import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/curriculum.dart';
import '../../data/models/practice.dart';
import '../../data/repositories/practice_builder.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../practice/practice_page.dart';
import 'rule_page.dart';

/// Opens a lesson (rule page first for rule lessons) and refreshes the
/// path and stats when the user comes back.
Future<void> startLesson(BuildContext context, Lesson lesson) async {
  final builder = context.read<PracticeBuilder>();
  final learn = context.read<LearnViewModel>();
  final stats = context.read<StatsViewModel>();
  final unit = learn.unitOf(lesson);
  final title = lessonLabel(lesson, unit);

  Future<void> practice(BuildContext ctx) => PracticePage.open(
        ctx,
        kind: SessionKind.lesson,
        lessonId: lesson.id,
        title: title,
        source: () async => builder.forLesson(lesson),
      );

  if (lesson.kind == LessonKind.rule) {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (ctx) => RuleLessonPage(
        rule: lesson.rule!,
        eyebrow: unit != null ? 'Bölüm ${unit.number} · Kural' : 'Kural',
        onStart: () async {
          await practice(ctx);
          if (ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    ));
  } else {
    await practice(context);
  }
  await learn.load();
  await stats.loadStats();
}

/// "Bölüm 3 · Ders 2" style label.
String lessonLabel(Lesson lesson, Unit? unit) {
  final name = lesson.kind == LessonKind.rule
      ? lesson.title
      : 'Ders ${_wordLessonNumber(lesson, unit)}';
  return unit == null ? name : 'Bölüm ${unit.number} · $name';
}

int _wordLessonNumber(Lesson lesson, Unit? unit) {
  if (unit == null) return lesson.indexInUnit + 1;
  final wordLessons = unit.lessons.where((l) => l.kind == LessonKind.words).toList();
  return wordLessons.indexWhere((l) => l.id == lesson.id) + 1;
}

String lessonName(Lesson lesson, Unit? unit) => lesson.kind == LessonKind.rule
    ? lesson.title
    : 'Ders ${_wordLessonNumber(lesson, unit)}';
