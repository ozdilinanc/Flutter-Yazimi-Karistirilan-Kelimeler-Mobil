import 'spelling_rule_model.dart';
import 'word_model.dart';

enum LessonKind { rule, words }

/// One step on the learning path.
class Lesson {
  final String id; // stable: "<unitId>.<n>"
  final String unitId;
  final int indexInUnit; // 0-based
  final LessonKind kind;
  final String title;
  final SpellingRuleModel? rule; // kind == rule
  final List<WordModel> words; // kind == words

  const Lesson({
    required this.id,
    required this.unitId,
    required this.indexInUnit,
    required this.kind,
    required this.title,
    this.rule,
    this.words = const [],
  });

  String get meta => kind == LessonKind.rule
      ? 'Kural · ${rule!.exercises.length} cümle'
      : '${words.length} kelime';
}

/// A titled group of lessons ("Birleşik sözcükler II").
class Unit {
  final String id;
  final int number; // 1-based, shown to user
  final String title;
  final String description;
  final List<Lesson> lessons;

  const Unit({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.lessons,
  });
}

/// What the user has finished on the path.
class PathProgress {
  /// lessonId -> best accuracy (0..1)
  final Map<String, double> completed;

  const PathProgress({this.completed = const {}});

  bool isDone(String lessonId) => completed.containsKey(lessonId);

  factory PathProgress.fromJson(Map<String, dynamic> json) => PathProgress(
        completed: (json['completed'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
      );

  Map<String, dynamic> toJson() => {'completed': completed};
}
