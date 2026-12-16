import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/app_theme.dart';
import 'package:yazimi_karistirilan_kelimeler/core/theme/type.dart';
import 'package:yazimi_karistirilan_kelimeler/data/models/duel.dart';
import 'package:yazimi_karistirilan_kelimeler/data/repositories/duel_repository.dart';
import 'package:yazimi_karistirilan_kelimeler/views/duel/duel_lobby_page.dart';

/// A room whose members, host role and start time the test controls.
class _LobbyRepo extends DemoDuelRepository {
  List<String> players;
  bool isHost;
  Duration? startIn;
  int starts = 0;
  _LobbyRepo(this.players, {this.isHost = true, this.startIn});

  DuelLobby get _state => DuelLobby(players: players, isHost: isHost, startIn: startIn);

  @override
  Future<DuelLobby> join(String code, String name) async => _state;
  @override
  Future<DuelLobby> lobby(String code) async => _state;
  @override
  Future<DuelLobby> start(String code) async {
    starts++;
    startIn = const Duration(seconds: 3);
    return _state;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    for (final w in [FontWeight.w400, FontWeight.w500, FontWeight.w600, FontWeight.w700]) {
      AppType.serif(size: 12, weight: w);
    }
    AppType.textTheme(Colors.black, Colors.grey);
    await GoogleFonts.pendingFonts();
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });

  /// Opens the lobby from a button so a pop has somewhere to go.
  var clock = DateTime(2026);
  /// Moves the test clock and the widget clock together.
  Future<void> advance(WidgetTester t, Duration d) async {
    clock = clock.add(d);
    await t.pump(d);
  }

  Future<ValueNotifier<bool?>> open(WidgetTester t, _LobbyRepo repo, {DuelSeries? series}) async {
    final result = ValueNotifier<bool?>(null);
    t.view.physicalSize = const Size(1125, 2436);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.sariTheme,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result.value = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => DuelLobbyPage(
                code: 'JR65MZ',
                name: 'Deniz',
                repository: repo,
                series: series,
                now: () => clock,
              ),
            ),
          ),
          child: const Text('aç'),
        ),
      ),
    ));
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.tap(find.text('aç'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.runAsync(() => GoogleFonts.pendingFonts());
    await t.pump(const Duration(milliseconds: 300));
    return result;
  }

  testWidgets('alone, the host sees the code and cannot start yet', (t) async {
    await open(t, _LobbyRepo(['Deniz']));
    expect(find.text('JR65MZ'), findsOneWidget);
    expect(find.text('Arkadaşın bekleniyor…'), findsOneWidget);
    final button = t.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('a friend joining lets the host start, and everyone counts down', (t) async {
    final repo = _LobbyRepo(['Deniz']);
    final result = await open(t, repo);
    repo.players = ['Deniz', 'Ece'];
    await advance(t, const Duration(seconds: 2)); // next poll
    await t.pump();
    expect(find.text('Ece'), findsOneWidget);
    expect(find.text('Başlat'), findsOneWidget);

    await t.tap(find.text('Başlat'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    expect(repo.starts, 1);
    expect(find.text('3'), findsOneWidget);

    await advance(t, const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    expect(result.value, isNull);
    await advance(t, const Duration(seconds: 3));
    await t.pumpAndSettle();
    expect(result.value, isTrue); // the race begins
  });

  testWidgets('a guest waits for the host and follows the host\'s start', (t) async {
    final repo = _LobbyRepo(['Ece', 'Deniz'], isHost: false);
    final result = await open(t, repo);
    expect(find.text('Oda sahibi bekleniyor…'), findsOneWidget);
    expect(find.text('Başlat'), findsNothing);

    repo.startIn = const Duration(seconds: 3);
    await advance(t, const Duration(seconds: 2));
    await t.pump();
    expect(find.text('Başlıyor'.toUpperCase()), findsOneWidget);
    await advance(t, const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(result.value, isTrue);
  });

  testWidgets('joining a room that already started goes straight to the race', (t) async {
    final result = await open(t, _LobbyRepo(['Ece', 'Deniz'], isHost: false, startIn: const Duration(seconds: -20)));
    await t.pump(const Duration(milliseconds: 300));
    await t.pumpAndSettle();
    expect(result.value, isTrue);
  });

  testWidgets('leaving the lobby does not start a race', (t) async {
    final result = await open(t, _LobbyRepo(['Deniz']));
    await t.pageBack();
    await t.pumpAndSettle();
    expect(result.value, isNull);
  });

  testWidgets('copy button copies only the 6-character code', (t) async {
    String? copied;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await open(t, _LobbyRepo(['Deniz']));
    await t.tap(find.text('Kodu kopyala'));
    await t.pump();
    expect(copied, 'JR65MZ');
  });

  testWidgets('rematch lobby shows series score and waiting rival until they join', (t) async {
    const series = DuelSeries(
      roundsPlayed: 1,
      standings: [
        DuelSeriesEntry(name: 'Deniz', isMe: true, wins: 1, totalPoints: 1400, totalCorrect: 8, totalQuestions: 10),
        DuelSeriesEntry(name: 'Ece', isMe: false, wins: 0, totalPoints: 1000, totalCorrect: 6, totalQuestions: 10),
      ],
    );
    final repo = _LobbyRepo(['Deniz']);
    await open(t, repo, series: series);

    expect(find.text('RÖVANŞ · 2. TUR'), findsOneWidget);
    expect(find.text('Öndesin.'), findsOneWidget);
    expect(find.text('1400 puan'), findsOneWidget);
    expect(find.text('1000 puan'), findsOneWidget);
    expect(find.text('bekleniyor…'), findsOneWidget);
    expect(find.text('Rakibin rövanşa katılması bekleniyor…'), findsOneWidget);

    repo.players = ['Deniz', 'Ece'];
    await advance(t, const Duration(seconds: 2));
    await t.pump();

    expect(find.text('bekleniyor…'), findsNothing);
    expect(find.text('hazır'), findsOneWidget);
    expect(find.text('2. Turu başlat'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
