import 'package:flutter/foundation.dart';
import '../data/models/curriculum.dart';
import '../data/repositories/curriculum_repository.dart';

enum LessonState { done, current, locked }

/// The learning path and where the user is on it.
class LearnViewModel extends ChangeNotifier {
  final CurriculumRepository repository;
  LearnViewModel({required this.repository});

  List<Unit> _units = [];
  List<Lesson> _lessons = [];
  PathProgress _progress = const PathProgress();
  bool _loaded = false;

  List<Unit> get units => _units;
  bool get loaded => _loaded;
  PathProgress get progress => _progress;

  Future<void> load() async {
    _units = await repository.getUnits();
    _lessons = _units.expand((u) => u.lessons).toList();
    _progress = await repository.getProgress();
    _loaded = true;
    notifyListeners();
  }

  /// The path is linear: a lesson opens once everything before it is done.
  /// Finished lessons can always be replayed.
  LessonState stateOf(Lesson lesson) {
    if (_progress.isDone(lesson.id)) return LessonState.done;
    return lesson.id == nextLesson?.id ? LessonState.current : LessonState.locked;
  }

  Lesson? get nextLesson {
    for (final l in _lessons) {
      if (!_progress.isDone(l.id)) return l;
    }
    return null;
  }

  Unit? unitOf(Lesson lesson) =>
      _units.where((u) => u.id == lesson.unitId).firstOrNull;

  int get doneCount => _lessons.where((l) => _progress.isDone(l.id)).length;
  int get lessonCount => _lessons.length;

  int get learnedWordCount => _lessons
      .where((l) => _progress.isDone(l.id))
      .fold(0, (sum, l) => sum + l.words.length);

  int doneInUnit(Unit u) => u.lessons.where((l) => _progress.isDone(l.id)).length;
}
