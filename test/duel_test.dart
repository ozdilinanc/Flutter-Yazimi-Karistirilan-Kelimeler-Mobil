import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/data/datasources/preferences_data_source.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/duel.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/curriculum_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/duel_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/practice_builder.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/spelling_rules_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/stats_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/word_repository.dart';

DuelPlayer player(int correct, int seconds) => DuelPlayer(
      name: 'x',
      correct: correct,
      total: 10,
      time: Duration(seconds: seconds),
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

  group('verdict', () {
    test('more correct answers wins regardless of time', () {
      expect(player(8, 90).against(player(7, 10)), DuelVerdict.won);
      expect(player(6, 10).against(player(7, 90)), DuelVerdict.lost);
    });

    test('equal answers: faster wins, a tiny gap is a draw', () {
      expect(player(7, 40).against(player(7, 60)), DuelVerdict.won);
      expect(player(7, 60).against(player(7, 40)), DuelVerdict.lost);
      expect(player(7, 40).against(player(7, 41)), DuelVerdict.draw);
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
      final me = player(5, 50);
      final r1 = (await repo.submit('K7MQ2X', me)).single;
      final r2 = (await repo.submit('K7MQ2X', me)).single;
      expect(r1.correct, r2.correct);
      expect(r1.name, r2.name);
      expect(r1.correct, inInclusiveRange(0, 10));
    });
  });
}
