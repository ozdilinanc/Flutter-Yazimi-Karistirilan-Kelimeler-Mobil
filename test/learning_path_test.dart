import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/core/utils/turkish.dart';
import 'package:yazimi_karistirilan_kelimeler/data/datasources/preferences_data_source.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/curriculum.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/practice.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/curriculum_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/practice_builder.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/spelling_rules_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/stats_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/word_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/viewmodels/learn_viewmodel.dart';
import 'package:yazimi_karistirilan_kelimeler/viewmodels/practice_session_viewmodel.dart';
import 'package:yazimi_karistirilan_kelimeler/viewmodels/time_attack_viewmodel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferencesDataSource prefs;
  late WordRepository words;
  late StatsRepository stats;
  late CurriculumRepository curriculum;

  CurriculumRepository newCurriculum() => CurriculumRepository(
        wordRepository: words,
        rulesRepository: SpellingRulesRepository(),
        prefs: prefs,
      );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesDataSource();
    words = WordRepository();
    stats = StatsRepository(prefsDataSource: prefs);
    curriculum = newCurriculum();
  });

  group('learning path', () {
    test('contains every word exactly once', () async {
      final all = await words.getAllWords();
      final lessons = await curriculum.getAllLessons();
      final onPath = lessons.expand((l) => l.words).map((w) => w.id).toList();
      expect(onPath.length, all.length);
      expect(onPath.toSet().length, all.length);
    });

    test('teaches every rule exactly once', () async {
      final all = await SpellingRulesRepository().getAllRules();
      final lessons = await curriculum.getAllLessons();
      final onPath = lessons.where((l) => l.rule != null).map((l) => l.rule!.id).toList();
      expect(onPath.toSet(), all.map((r) => r.id).toSet());
      expect(onPath.length, all.length);
    });

    test('every rule has a side-by-side table, and decisions are complete', () async {
      for (final r in await SpellingRulesRepository().getAllRules()) {
        expect(r.table, isNotNull, reason: r.id);
        expect(r.table!.rows.length, greaterThanOrEqualTo(3), reason: r.id);
        final d = r.decision;
        if (d != null) {
          expect(d.question, isNotEmpty, reason: r.id);
          expect(d.yes.title, isNotEmpty, reason: r.id);
          expect(d.no.title, isNotEmpty, reason: r.id);
        }
      }
    });

    test('dativeOf puts the right suffix on a name', () {
      expect(dativeOf('Ece'), "Ece'ye");
      expect(dativeOf('Deniz'), "Deniz'e");
      expect(dativeOf('Kaan'), "Kaan'a");
      expect(dativeOf('Mert'), "Mert'e");
      expect(dativeOf('Zeynep'), "Zeynep'e");
      expect(dativeOf('Kerem'), "Kerem'e");
      expect(dativeOf('Ali'), "Ali'ye");
      expect(dativeOf('Oya'), "Oya'ya");
      expect(dativeOf('Işık'), "Işık'a");
    });

    test('lesson ids are unique and the path is the same every time', () async {
      final a = await curriculum.getAllLessons();
      final b = await newCurriculum().getAllLessons();
      expect(a.map((l) => l.id).toSet().length, a.length);
      expect(a.map((l) => l.id).toList(), b.map((l) => l.id).toList());
      expect(
        a.map((l) => l.words.map((w) => w.id).join(',')).toList(),
        b.map((l) => l.words.map((w) => w.id).join(',')).toList(),
      );
    });

    test('starts with the basic rules, and word lessons stay small', () async {
      final units = await curriculum.getUnits();
      expect(units.first.lessons.every((l) => l.kind == LessonKind.rule), isTrue);
      for (final l in units.expand((u) => u.lessons).where((l) => l.kind == LessonKind.words)) {
        expect(l.words.length, inInclusiveRange(4, 12), reason: l.id);
      }
    });

    test('only the next lesson is open', () async {
      final vm = LearnViewModel(repository: curriculum);
      await vm.load();
      final lessons = vm.units.expand((u) => u.lessons).toList();
      expect(vm.stateOf(lessons[0]), LessonState.current);
      expect(vm.stateOf(lessons[1]), LessonState.locked);

      await curriculum.markLessonDone(lessons[0].id, 1);
      await vm.load();
      expect(vm.stateOf(lessons[0]), LessonState.done);
      expect(vm.stateOf(lessons[1]), LessonState.current);
    });
  });

  group('practice session', () {
    Future<PracticeSessionViewModel> lessonSession() async {
      final lesson = (await curriculum.getAllLessons())
          .firstWhere((l) => l.kind == LessonKind.words);
      final builder = PracticeBuilder(words: words, stats: stats, curriculum: curriculum);
      return PracticeSessionViewModel(
        kind: SessionKind.lesson,
        questions: builder.forLesson(lesson),
        stats: stats,
        curriculum: curriculum,
        lessonId: lesson.id,
      );
    }

    Future<void> play(PracticeSessionViewModel vm, {required int wrong}) async {
      for (var i = 0; i < vm.total; i++) {
        final q = vm.current;
        vm.answer(i < wrong ? 1 - q.correctIndex : q.correctIndex);
        await vm.next();
      }
    }

    test('a lesson passes at 75% and is saved', () async {
      final vm = await lessonSession();
      await play(vm, wrong: 2); // 8/10
      expect(vm.outcome!.passed, isTrue);
      expect((await curriculum.getProgress()).isDone(vm.lessonId!), isTrue);
    });

    test('a failed lesson stays open and missed words go on the list', () async {
      final vm = await lessonSession();
      await play(vm, wrong: 4); // 6/10
      expect(vm.outcome!.passed, isFalse);
      expect((await curriculum.getProgress()).isDone(vm.lessonId!), isFalse);
      expect((await stats.getStats()).mistakeCounts, isNotEmpty);
    });

    test('answering a listed word correctly takes it off the list', () async {
      final first = await lessonSession();
      await play(first, wrong: 10);
      final listed = (await stats.getStats()).mistakeCounts.keys.toSet();
      expect(listed, isNotEmpty);

      final builder = PracticeBuilder(words: words, stats: stats, curriculum: curriculum);
      final review = PracticeSessionViewModel(
        kind: SessionKind.review,
        questions: await builder.review(),
        stats: stats,
        curriculum: curriculum,
      );
      await play(review, wrong: 0);
      expect((await stats.getStats()).mistakeCounts, isEmpty);
    });

    test('findWrong builds 4 distinct options with 1 misspelled target', () async {
      final builder = PracticeBuilder(words: words, stats: stats, curriculum: curriculum);
      final qs = await builder.findWrong();
      expect(qs.length, PracticeBuilder.sessionLength);
      for (final q in qs) {
        expect(q.kind, QuestionKind.findWrong);
        expect(q.options.length, 4);
        expect(q.options.map((o) => o.toLowerCase()).toSet().length, 4);
        expect(q.word, isNotNull);
        expect(q.options[q.correctIndex], q.word!.primaryWrong);
      }
    });

    test('TimeAttackViewModel tracks bestTimeAttackCorrect and ignores double-taps', () async {
      final vm = TimeAttackViewModel(wordRepository: words, statsRepository: stats);
      await vm.startGame();
      final q0 = vm.currentQuestion!;
      vm.answer(q0.correctOptionIndex);
      vm.answer(q0.correctOptionIndex); // double-tap during 250ms feedback window
      expect(vm.correctCount, 1);
      expect(vm.isNewRecord, isTrue);
      await vm.finishGame();
      await vm.loadBest();
      expect(vm.bestCorrect, 1);
      expect((await stats.getStats()).bestTimeAttackCorrect, 1);
      vm.dispose();
    });
  });

  group('turkish text', () {
    test('folds dotted and dotless i correctly', () {
      expect(trFold('IŞIK'), 'ışık');
      expect(trFold('İLKGÖZ'), 'ilkgöz');
      expect(trFold('hâlâ'), 'hala');
    });

    test('sorts in Turkish alphabetical order', () {
      final list = ['zil', 'çay', 'ceviz', 'ılık', 'iğne', 'şeker', 'su']..sort(compareTr);
      expect(list, ['ceviz', 'çay', 'ılık', 'iğne', 'su', 'şeker', 'zil']);
    });
  });
}
