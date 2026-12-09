import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/core/sound/sound_service.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/app_theme.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/type.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/duel.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/practice.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/word_model.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/duel_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/views/duel/duel_result_page.dart';

class _FakeRepo implements DuelRepository {
  final List<DuelPlayer> rivals;
  final bool fail;
  _FakeRepo(this.rivals, {this.fail = false});

  @override
  bool get isDemo => false;
  @override
  Future<String> savedName() async => '';
  @override
  Future<void> saveName(String name) async {}
  @override
  Future<bool> createRoom(String code) async => true;
  @override
  Future<bool> roomExists(String code) async => true;
  @override
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me) async {
    if (fail) throw const DuelUnavailable();
    return rivals;
  }

  @override
  Future<List<DuelPlayer>> others(String code) async => rivals;
}

Widget host(int myCorrect, int mySeconds, List<DuelPlayer> others, {bool fail = false}) {
  final outcome = SessionOutcome(
    kind: SessionKind.duel,
    total: 10,
    correct: myCorrect,
    missedWords: const [
      WordModel(
        id: 'w1',
        correct: 'herkes',
        wrongVariants: ['herkez'],
        category: 'Günlük Yaşam',
        meaning: '',
        exampleSentence: '',
        tip: '',
      ),
    ],
    missedSentences: const [],
    passed: true,
  );
  return MaterialApp(
    theme: AppTheme.sariTheme,
    home: Scaffold(
      body: DuelResultPage(
        code: 'JR65MZ',
        name: 'Deniz',
        outcome: outcome,
        elapsed: Duration(seconds: mySeconds),
        repository: _FakeRepo(others, fail: fail),
        onRematch: () {},
        onDone: () {},
      ),
    ),
  );
}

DuelPlayer rival(int correct, int seconds) => DuelPlayer(
      name: 'Ece',
      correct: correct,
      total: 10,
      time: Duration(seconds: seconds),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  // Load the bundled fonts once, outside any test, so their async load
  // notification does not land inside the first test.
  setUpAll(() async {
    // No audio plugin in tests: mute the sounds the result page plays.
    SharedPreferences.setMockInitialValues({});
    await SoundService.instance.setEnabled(false);
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
      AppType.serif(size: 12, weight: w);
    }
    AppType.textTheme(Colors.black, Colors.grey);
    await GoogleFonts.pendingFonts();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });

  Future<void> show(WidgetTester t, Widget w) async {
    t.view.physicalSize = const Size(1125, 2436);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(w);
    // Bundled fonts load asynchronously; let them finish before asserting.
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pumpAndSettle(const Duration(milliseconds: 100));
    // Widgets that appear once the future resolves may load fonts too.
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await t.pump(const Duration(seconds: 1));
  }

  testWidgets('won: headline, both scores, missed word', (t) async {
    await show(t, host(9, 50, [rival(6, 70)]));
    expect(find.text('Kazandın.'), findsOneWidget);
    expect(find.text('SEN'), findsOneWidget);
    expect(find.text('ECE'), findsOneWidget); // Eyebrow uppercases
    expect(find.textContaining('9', findRichText: true), findsWidgets);
    expect(find.text('herkes'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('lost', (t) async {
    await show(t, host(5, 50, [rival(8, 70)]));
    expect(find.text('Kaybettin.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('draw', (t) async {
    await show(t, host(7, 50, [rival(7, 51)]));
    expect(find.text('Berabere.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('several players: ranking lists everyone, I lose to the best', (t) async {
    await show(t, host(6, 50, [rival(9, 60), DuelPlayer(name: 'Mert', correct: 7, total: 10, time: const Duration(seconds: 40))]));
    expect(find.text('Kaybettin.'), findsOneWidget);
    expect(find.text('SIRALAMA'), findsOneWidget);
    expect(find.text('Deniz (sen)'), findsOneWidget);
    expect(find.text('Mert'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a failed submit offers to try again', (t) async {
    await show(t, host(6, 50, const [], fail: true));
    expect(find.text('Sonucun kaydedilemedi.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no rival yet shows the waiting message and a refresh button', (t) async {
    await show(t, host(7, 50, const []));
    expect(find.text('Sonucun kaydedildi.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
