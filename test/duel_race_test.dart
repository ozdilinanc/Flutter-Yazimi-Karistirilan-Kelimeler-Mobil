import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/core/sound/sound_service.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/app_theme.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/type.dart';
import 'package:yazimi_karistirilan_kelimeler/data/datasources/preferences_data_source.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/duel.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/practice.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/curriculum_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/spelling_rules_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/stats_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/word_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/views/duel/duel_race_page.dart';

const _questions = [
  PracticeQuestion(kind: QuestionKind.choice, options: ['Yüksekokul', 'Yüksek okul'], correctIndex: 0),
  PracticeQuestion(kind: QuestionKind.choice, options: ['Tembih', 'Tenbih'], correctIndex: 1),
];

// The ghost got the first right (2.0 s -> 180) and the second wrong.
const _ghost = DuelPlayer(
  name: 'Ece',
  correct: 1,
  total: 2,
  time: Duration(seconds: 6),
  points: 180,
  answers: [DuelAnswer(0, 2000), DuelAnswer(0, 4000)],
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await SoundService.instance.setEnabled(false);
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
      AppType.serif(size: 12, weight: w);
    }
    AppType.textTheme(Colors.black, Colors.grey);
    await GoogleFonts.pendingFonts();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });

  Future<DuelRun?> race(WidgetTester t, {DuelPlayer? ghost}) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(1125, 2436);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final prefs = PreferencesDataSource();
    final words = WordRepository();
    DuelRun? finished;
    await t.pumpWidget(MultiProvider(
      providers: [
        Provider<StatsRepository>.value(value: StatsRepository(prefsDataSource: prefs)),
        Provider<CurriculumRepository>.value(
          value: CurriculumRepository(
            wordRepository: words,
            rulesRepository: SpellingRulesRepository(),
            prefs: prefs,
          ),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.sariTheme,
        home: DuelRacePage(
          code: 'JR65MZ',
          questions: _questions,
          ghost: ghost,
          resultBuilder: (context, run, done) {
            finished = run;
            return const Text('SONUC');
          },
        ),
      ),
    ));
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(milliseconds: 300));
    return finished;
  }

  testWidgets('answering shows both players\' points and moves on by itself', (t) async {
    await race(t, ghost: _ghost);
    expect(find.text('Yüksekokul'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 1500)); // 1.5 s on the clock
    await t.tap(find.text('Yüksekokul'));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('+', findRichText: true), findsWidgets);
    expect(find.text('+180'), findsOneWidget); // the ghost's points
    expect(find.text('Sıradaki'), findsOneWidget);
    await t.pump(const Duration(milliseconds: 2500)); // auto-advance
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Tembih'), findsOneWidget);
    expect(find.textContaining('Süre doldu', findRichText: true), findsNothing);
  });

  testWidgets('ten seconds without an answer is a wrong answer', (t) async {
    await race(t);
    await t.pump(const Duration(seconds: 10));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Süre doldu', findRichText: true), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Tembih'), findsOneWidget); // moved on to question 2
    // Leave the second one unanswered too and the run ends with two timeouts.
    await t.pump(const Duration(seconds: 10));
    await t.pump(const Duration(seconds: 3));
    await t.pump(const Duration(milliseconds: 500));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('SONUC'), findsOneWidget);
  });
}
