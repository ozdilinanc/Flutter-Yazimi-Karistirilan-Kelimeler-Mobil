import 'dart:math';
import '../models/curriculum.dart';
import '../models/practice.dart';
import '../models/spelling_rule_model.dart';
import '../models/word_model.dart';
import 'curriculum_repository.dart';
import 'stats_repository.dart';
import 'word_repository.dart';

/// Turns lessons, mistakes and the word pool into question lists.
class PracticeBuilder {
  final WordRepository words;
  final StatsRepository stats;
  final CurriculumRepository curriculum;
  final Random _rng;

  PracticeBuilder({
    required this.words,
    required this.stats,
    required this.curriculum,
    Random? random,
  }) : _rng = random ?? Random();

  static const int sessionLength = 10;

  /// The rule's exercise sentences, shuffled.
  List<PracticeQuestion> forRule(SpellingRuleModel rule) {
    final items = [...rule.exercises]..shuffle(_rng);
    return items
        .map((e) => PracticeQuestion(
              kind: QuestionKind.sentence,
              shown: e.sentence,
              correctIndex: e.isCorrect ? 0 : 1,
              correction: e.correction,
              explanation: e.explanation,
            ))
        .toList();
  }

  List<PracticeQuestion> forLesson(Lesson lesson) {
    if (lesson.kind == LessonKind.rule) return forRule(lesson.rule!);
    // Every word once as a choice, then two of them again as a judge
    // question so the spelling has to be recalled, not just recognised.
    final ws = [...lesson.words]..shuffle(_rng);
    final questions = ws.map(choice).toList();
    final again = ([...ws]..shuffle(_rng)).take(2);
    questions.addAll(again.map(judge));
    return questions;
  }

  /// Today's practice: words you got wrong first, then words from lessons
  /// you have finished, then anything from the first unit.
  Future<List<PracticeQuestion>> daily() async {
    final all = await words.getAllWords();
    final byId = {for (final w in all) w.id: w};
    final s = await stats.getStats();
    final progress = await curriculum.getProgress();
    final lessons = await curriculum.getAllLessons();

    final picked = <WordModel>[];
    final mistakes = s.mistakeCounts.keys.map((id) => byId[id]).whereType<WordModel>().toList()
      ..shuffle(_rng);
    picked.addAll(mistakes.take(4));

    final learned = lessons
        .where((l) => progress.isDone(l.id))
        .expand((l) => l.words)
        .where((w) => !picked.contains(w))
        .toList()
      ..shuffle(_rng);
    picked.addAll(learned.take(sessionLength - picked.length));

    if (picked.length < sessionLength) {
      final rest = all.where((w) => w.category == 'Günlük Yaşam' && !picked.contains(w)).toList()
        ..shuffle(_rng);
      picked.addAll(rest.take(sessionLength - picked.length));
    }
    picked.shuffle(_rng);
    return [
      for (var i = 0; i < picked.length; i++)
        i % 3 == 2 ? judge(picked[i]) : choice(picked[i]),
    ];
  }

  /// The friend quiz: the same words in the same order for a given [seed],
  /// so everyone who uses one room code gets the same questions. Build the
  /// [PracticeBuilder] with `Random(seed)` for the choices to match too.
  Future<List<PracticeQuestion>> forDuel() async {
    final all = [...await words.getAllWords()]..sort((a, b) => a.id.compareTo(b.id));
    all.shuffle(_rng);
    return [
      for (var i = 0; i < sessionLength; i++) i % 3 == 2 ? judge(all[i]) : choice(all[i]),
    ];
  }

  Future<List<PracticeQuestion>> review() async {
    final all = await words.getAllWords();
    final byId = {for (final w in all) w.id: w};
    final s = await stats.getStats();
    final entries = s.mistakeCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries
        .map((e) => byId[e.key])
        .whereType<WordModel>()
        .take(12)
        .map(choice)
        .toList()
      ..shuffle(_rng);
  }

  Future<List<PracticeQuestion>> quick(QuestionKind kind) async {
    final all = [...await words.getAllWords()]..shuffle(_rng);
    return all
        .take(sessionLength)
        .map(kind == QuestionKind.judge ? judge : choice)
        .toList();
  }

  /// Four spellings per question: three correct words and one misspelled
  /// target word. The user picks the misspelled one.
  Future<List<PracticeQuestion>> findWrong({int count = sessionLength}) async {
    final all = [...await words.getAllWords()]..shuffle(_rng);
    if (all.length < 4) return const [];

    final questions = <PracticeQuestion>[];
    for (final target in all) {
      if (questions.length >= count) break;
      final wrong = target.primaryWrong;
      if (wrong.isEmpty) continue;

      final used = <String>{
        target.correct.toLowerCase(),
        wrong.toLowerCase(),
      };
      final distractors = <String>[];
      // Pick 3 distinct correct words from random starting offsets.
      final start = _rng.nextInt(all.length);
      for (var offset = 0; offset < all.length && distractors.length < 3; offset++) {
        final cand = all[(start + offset) % all.length].correct;
        final lower = cand.toLowerCase();
        if (used.add(lower)) distractors.add(cand);
      }
      if (distractors.length < 3) continue;

      final options = <String>[wrong, ...distractors]..shuffle(_rng);
      questions.add(PracticeQuestion(
        kind: QuestionKind.findWrong,
        options: options,
        correctIndex: options.indexOf(wrong),
        word: target,
      ));
    }
    return questions;
  }

  PracticeQuestion choice(WordModel w) {
    final correctFirst = _rng.nextBool();
    return PracticeQuestion(
      kind: QuestionKind.choice,
      options: correctFirst ? [w.correct, w.primaryWrong] : [w.primaryWrong, w.correct],
      correctIndex: correctFirst ? 0 : 1,
      word: w,
    );
  }

  PracticeQuestion judge(WordModel w) {
    final showCorrect = _rng.nextBool();
    final wrong = w.wrongVariants.isEmpty
        ? w.primaryWrong
        : w.wrongVariants[_rng.nextInt(w.wrongVariants.length)];
    return PracticeQuestion(
      kind: QuestionKind.judge,
      shown: showCorrect ? w.correct : wrong,
      correctIndex: showCorrect ? 0 : 1,
      word: w,
    );
  }
}
