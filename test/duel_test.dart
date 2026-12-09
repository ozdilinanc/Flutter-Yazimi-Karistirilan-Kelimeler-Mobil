import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/data/datasources/preferences_data_source.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/duel.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/practice.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/curriculum_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/duel_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/practice_builder.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/spelling_rules_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/stats_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/word_repository.dart';

DuelPlayer player(int points) => DuelPlayer(
      name: 'x',
      correct: points ~/ 100,
      total: 10,
      time: const Duration(seconds: 40),
      points: points,
    );

PracticeQuestion question(int correctIndex) => PracticeQuestion(
      kind: QuestionKind.choice,
      options: const ['a', 'b'],
      correctIndex: correctIndex,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('room codes', () {
    test('are six valid characters and round-trip', () {
      for (var i = 0; i < 200; i++) {
        final code = DuelCode.generate(Random(i).nextInt(1 << 30));
        expect(code.length, DuelCode.length);
        expect(DuelCode.normalize(code), code);
      }
    });

    test('accept lower case and spaces, reject look-alikes and wrong length', () {
      expect(DuelCode.normalize(' k7mq2x '), 'K7MQ2X');
      expect(DuelCode.normalize('K7MQ2'), isNull);
      expect(DuelCode.normalize('K7MQ2O'), isNull); // O is not in the alphabet
    });
  });

  group('points', () {
    test('wrong or late answers earn nothing', () {
      expect(DuelScoring.points(correct: false, ms: 500), 0);
      expect(DuelScoring.points(correct: false, ms: 10000), 0);
    });

    test('a right answer is 100 plus up to 100 for speed', () {
      expect(DuelScoring.points(correct: true, ms: 0), 200);
      expect(DuelScoring.points(correct: true, ms: 5000), 150);
      expect(DuelScoring.points(correct: true, ms: 10000), 100);
      expect(DuelScoring.points(correct: true, ms: 99999), 100); // never below the base
      expect(DuelScoring.maxPerQuestion, 200);
    });

    test('a run is scored question by question', () {
      final run = DuelRun(
        questions: [question(0), question(1), question(0)],
        answers: const [
          DuelAnswer(0, 2000), // right, 180
          DuelAnswer(0, 3000), // wrong
          DuelAnswer(DuelAnswer.timedOut, 10000), // time ran out
        ],
        missedWords: const [],
      );
      final me = DuelPlayer.fromRun('Deniz', run);
      expect(me.correct, 1);
      expect(me.total, 3);
      expect(me.points, 180);
      expect(me.time, const Duration(milliseconds: 15000));
      expect(me.pointsAt(0, run.questions), 180);
      expect(me.pointsAt(1, run.questions), 0);
      expect(me.pointsAt(5, run.questions), isNull);
    });
  });

  group('verdict', () {
    test('more points wins', () {
      expect(player(1400).against(player(1000)), DuelVerdict.won);
      expect(player(900).against(player(1000)), DuelVerdict.lost);
    });

    test('a gap under 25 points is a draw', () {
      expect(player(1000).against(player(1010)), DuelVerdict.draw);
      expect(player(1000).against(player(1024)), DuelVerdict.draw);
      expect(player(1000).against(player(1025)), DuelVerdict.lost);
    });
  });

  group('same code, same questions', () {
    late WordRepository words;
    late PreferencesDataSource prefs;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      prefs = PreferencesDataSource();
      words = WordRepository();
    });

    PracticeBuilder builderFor(String code) => PracticeBuilder(
          words: words,
          stats: StatsRepository(prefsDataSource: prefs),
          curriculum: CurriculumRepository(
            wordRepository: words,
            rulesRepository: SpellingRulesRepository(),
            prefs: prefs,
          ),
          random: Random(DuelCode.seedOf(code)),
        );

    String fingerprint(List q) =>
        q.map((e) => '${e.kind}|${e.options}|${e.shown}|${e.correctIndex}|${e.word?.id}').join('\n');

    test('two phones get identical questions', () async {
      final a = await builderFor('K7MQ2X').forDuel();
      final b = await builderFor('K7MQ2X').forDuel();
      expect(a.length, 10);
      expect(fingerprint(a), fingerprint(b));
    });

    test('a different code gives a different set', () async {
      final a = await builderFor('K7MQ2X').forDuel();
      final b = await builderFor('H3PA9C').forDuel();
      expect(fingerprint(a), isNot(fingerprint(b)));
    });

    test('demo opponent is stable for a code and within range', () async {
      final repo = DemoDuelRepository();
      SharedPreferences.setMockInitialValues({});
      final me = player(700);
      final r1 = (await repo.submit('K7MQ2X', me)).single;
      final r2 = (await repo.submit('K7MQ2X', me)).single;
      expect(r1.correct, r2.correct);
      expect(r1.name, r2.name);
      expect(r1.correct, inInclusiveRange(0, 10));
    });
  });
}
