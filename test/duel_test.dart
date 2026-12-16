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

    test('extract finds codes inside invite messages without false positives', () {
      expect(DuelCode.extract('K7MQ2X'), 'K7MQ2X');
      expect(DuelCode.extract(' k7mq2x '), 'K7MQ2X');
      expect(
        DuelCode.extract('Doğru Yazım\'da yarışalım! Oda kodu: K7MQ2X'),
        'K7MQ2X',
      );
      expect(
        DuelCode.extract('Yazım Ustası\'nda yarışalım! Kodum: H3PA9C'),
        'H3PA9C',
      );
      expect(
        DuelCode.extract('Herkes burada mı? Kod: ABCEFG'),
        'ABCEFG',
      );
      expect(DuelCode.extract('Herkes geliyor'), isNull);
      expect(DuelCode.extract('merhaba dünya'), isNull);
    });
  });

  group('series tracking', () {
    test('records wins, losses, draws, and group standings across rounds', () {
      const empty = DuelSeries.empty();
      expect(empty.recordRound(player(1000), const []).hasRounds, isFalse);

      final r1 = empty.recordRound(
        const DuelPlayer(name: 'Deniz', correct: 8, total: 10, time: Duration(seconds: 40), points: 1400),
        const [DuelPlayer(name: 'Ece', correct: 6, total: 10, time: Duration(seconds: 45), points: 1000)],
      );
      expect(r1.roundsPlayed, 1);
      expect(r1.nextRoundNumber, 2);
      expect(r1.isHeadToHead, isTrue);
      expect(r1.me!.wins, 1);
      expect(r1.topRival!.wins, 0);

      // Draw within 25 points: neither gets a win, points still accumulate.
      final r2 = r1.recordRound(
        const DuelPlayer(name: 'Deniz', correct: 7, total: 10, time: Duration(seconds: 40), points: 1100),
        const [DuelPlayer(name: 'Ece', correct: 7, total: 10, time: Duration(seconds: 39), points: 1110)],
      );
      expect(r2.roundsPlayed, 2);
      expect(r2.me!.wins, 1);
      expect(r2.me!.totalPoints, 2500);
      expect(r2.topRival!.wins, 0);
      expect(r2.topRival!.totalPoints, 2110);

      // 3-player group round
      final r3 = const DuelSeries.empty().recordRound(
        const DuelPlayer(name: 'Deniz', correct: 7, total: 10, time: Duration(seconds: 40), points: 1100),
        const [
          DuelPlayer(name: 'Ece', correct: 9, total: 10, time: Duration(seconds: 30), points: 1600),
          DuelPlayer(name: 'Mert', correct: 5, total: 10, time: Duration(seconds: 50), points: 800),
        ],
      );
      expect(r3.isHeadToHead, isFalse);
      expect(r3.standings.first.name, 'Ece');
      expect(r3.standings.first.wins, 1);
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
