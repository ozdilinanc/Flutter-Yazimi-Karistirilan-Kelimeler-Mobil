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
  _FakeRepo(List<DuelPlayer> rivals, {this.fail = false}) : rivals = [...rivals];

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

  /// Rematch room a friend opened, if any.
  String? next;
  @override
  Future<DuelLobby> join(String code, String name) async => lobby(code);
  @override
  Future<DuelLobby> lobby(String code) async =>
      DuelLobby(players: const ['Deniz', 'Ece'], isHost: true, next: next);
  @override
  Future<DuelLobby> start(String code) async => lobby(code);
  @override
  Future<String> offerRematch(String code, String next) async => next;
}

/// Ten questions, the first [correct] answered right after 4 s (160 points
/// each), the rest wrong.
DuelRun runOf(int correct) {
  final questions = [
    for (var i = 0; i < 10; i++)
      const PracticeQuestion(kind: QuestionKind.choice, options: ['a', 'b'], correctIndex: 0),
  ];
  return DuelRun(
    questions: questions,
    answers: [for (var i = 0; i < 10; i++) DuelAnswer(i < correct ? 0 : 1, 4000)],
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
  );
}

Widget host(
  int myCorrect,
  List<DuelPlayer> others, {
  bool fail = false,
  _FakeRepo? repo,
  DuelSeries? series,
}) {
  return MaterialApp(
    theme: AppTheme.sariTheme,
    home: Scaffold(
      body: DuelResultPage(
        key: UniqueKey(),
        code: 'JR65MZ',
        name: 'Deniz',
        run: runOf(myCorrect),
        repository: repo ?? _FakeRepo(others, fail: fail),
        series: series,
        onRematch: () {},
        onDone: () {},
      ),
    ),
  );
}

DuelPlayer rival(int points, {String name = 'Ece'}) => DuelPlayer(
      name: name,
      correct: points ~/ 160,
      total: 10,
      time: const Duration(seconds: 60),
      points: points,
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
    await show(t, host(9, [rival(960)]));
    expect(find.text('Kazandın.'), findsOneWidget);
    expect(find.text('SEN'), findsOneWidget);
    expect(find.text('ECE'), findsOneWidget); // Eyebrow uppercases
    expect(find.textContaining('1440', findRichText: true), findsWidgets);
    expect(find.text('herkes'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('lost', (t) async {
    await show(t, host(5, [rival(1280)]));
    expect(find.text('Kaybettin.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('draw', (t) async {
    await show(t, host(7, [rival(1130)]));
    expect(find.text('Berabere.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('several players: ranking lists everyone, I lose to the best', (t) async {
    await show(t, host(6, [rival(1440), rival(1120, name: 'Mert')]));
    expect(find.text('Kaybettin.'), findsOneWidget);
    expect(find.text('SIRALAMA'), findsOneWidget);
    expect(find.text('Deniz (sen)'), findsOneWidget);
    expect(find.text('Mert'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('a failed submit offers to try again', (t) async {
    await show(t, host(6, const [], fail: true));
    expect(find.text('Sonucun kaydedilemedi.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('no rival yet says so and keeps looking', (t) async {
    await show(t, host(7, const []));
    expect(find.text('Sonucun kaydedildi.'), findsOneWidget);
    expect(find.text('Arkadaşın bekleniyor…'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('the result appears by itself once the friend has finished', (t) async {
    final repo = _FakeRepo(const []);
    await show(t, host(7, const [], repo: repo));
    expect(find.text('Kazandın.'), findsNothing);
    repo.rivals.add(rival(320));
    await t.pump(const Duration(seconds: 4)); // next poll
    await t.pump();
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    await t.pump();
    expect(find.text('Kazandın.'), findsOneWidget);
  });

  testWidgets('a friend rematch room turns the button into "Rövanşa katıl"', (t) async {
    final repo = _FakeRepo([rival(960)]);
    await show(t, host(9, const [], repo: repo));
    expect(find.text('Rövanş'), findsOneWidget);
    repo.next = 'K7MQ2X';
    await t.pump(const Duration(seconds: 4));
    await t.pump();
    expect(find.text('Rövanşa katıl'), findsOneWidget);
    expect(find.textContaining('rövanş odası açtı'), findsOneWidget);
  });

  testWidgets('shows cumulative series card when series has prior rounds', (t) async {
    const prior = DuelSeries(
      roundsPlayed: 1,
      standings: [
        DuelSeriesEntry(name: 'Deniz', isMe: true, wins: 1, totalPoints: 1400, totalCorrect: 8, totalQuestions: 10),
        DuelSeriesEntry(name: 'Ece', isMe: false, wins: 0, totalPoints: 1000, totalCorrect: 6, totalQuestions: 10),
      ],
    );
    await show(t, host(9, [rival(960)], series: prior));
    expect(find.text('SERI DURUMU · 2 TUR'), findsOneWidget);
    expect(find.text('Sen 2 — 0 Ece'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('shows minimalist Sorular comparison only when rival answers exist', (t) async {
    await show(t, host(9, [rival(960)]));
    expect(find.text('SORULAR'), findsNothing);

    final withAnswers = DuelPlayer(
      name: 'Ece',
      correct: 6,
      total: 10,
      time: const Duration(seconds: 50),
      points: 960,
      answers: [for (var i = 0; i < 10; i++) DuelAnswer(i < 6 ? 0 : 1, 3000)],
    );
    await show(t, host(9, [withAnswers]));
    await t.scrollUntilVisible(
      find.text('SORULAR'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('SORULAR'), findsOneWidget);
    expect(find.text('10 soru'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
