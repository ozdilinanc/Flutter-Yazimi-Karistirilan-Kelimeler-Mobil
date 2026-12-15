import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/duel.dart';

/// The server could not be reached or answered with an error.
class DuelUnavailable implements Exception {
  final String message;
  const DuelUnavailable([this.message = 'Sunucuya ulaşılamadı.']);
  @override
  String toString() => message;
}

/// Where friend-quiz rooms and results live.
abstract class DuelRepository {
  /// True while results come from a stand-in opponent, not real friends.
  bool get isDemo;

  Future<String> savedName();
  Future<void> saveName(String name);

  /// Opens a room for [code]; I become its host. False if the code is taken.
  Future<bool> createRoom(String code);

  /// Enters the lobby of [code] under [name].
  Future<DuelLobby> join(String code, String name);

  /// Who is in the room and whether it has started.
  Future<DuelLobby> lobby(String code);

  /// Host only: starts the race a few seconds from now for everyone.
  Future<DuelLobby> start(String code);

  /// Tells the room [code] that [next] is the rematch room. Returns the
  /// rematch code that stands (the first offer wins).
  Future<String> offerRematch(String code, String next);

  Future<bool> roomExists(String code);

  /// Stores my result and returns the other players' results for [code].
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me);

  /// The other players' results so far (for "Yenile").
  Future<List<DuelPlayer>> others(String code);
}

const _nameKey = 'duel_name_v1';

/// No server: the opponent is generated from the room code, so the screens
/// can be tried alone. Clearly labelled in the UI.
class DemoDuelRepository implements DuelRepository {
  static const _opponents = ['Ece', 'Deniz', 'Mert', 'Zeynep', 'Kerem'];

  @override
  bool get isDemo => true;

  @override
  Future<String> savedName() async =>
      (await SharedPreferences.getInstance()).getString(_nameKey) ?? '';

  @override
  Future<void> saveName(String name) async =>
      (await SharedPreferences.getInstance()).setString(_nameKey, name.trim());

  @override
  Future<bool> createRoom(String code) async => true;

  @override
  Future<bool> roomExists(String code) async => true;

  String _me = 'Sen';

  DuelLobby _lobby({Duration? startIn}) =>
      DuelLobby(players: [_me, 'Ece'], isHost: true, startIn: startIn);

  @override
  Future<DuelLobby> join(String code, String name) async {
    _me = name;
    return _lobby();
  }

  @override
  Future<DuelLobby> lobby(String code) async => _lobby();

  @override
  Future<DuelLobby> start(String code) async => _lobby(startIn: const Duration(seconds: 3));

  @override
  Future<String> offerRematch(String code, String next) async => next;

  @override
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me) => others(code, total: me.total);

  @override
  Future<List<DuelPlayer>> others(String code, {int total = 10}) async {
    final rng = Random(DuelCode.seedOf(code) ^ 0x5bd1e995);
    final correct = (total * 0.5).round() + rng.nextInt((total * 0.5).round() + 1);
    final right = correct.clamp(0, total);
    return [
      DuelPlayer(
        name: _opponents[rng.nextInt(_opponents.length)],
        correct: right,
        total: total,
        time: Duration(seconds: 35 + rng.nextInt(50)),
        points: right * 140,
      ),
    ];
  }
}

/// Talks to the Worker in `backend/`. A player is a random id kept on the
/// phone; no account, no personal data.
class HttpDuelRepository implements DuelRepository {
  static const _idKey = 'duel_player_id_v1';
  static const _timeout = Duration(seconds: 10);

  final String baseUrl;
  final http.Client _client;

  HttpDuelRepository(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();

  @override
  bool get isDemo => false;

  @override
  Future<String> savedName() async =>
      (await SharedPreferences.getInstance()).getString(_nameKey) ?? '';

  @override
  Future<void> saveName(String name) async =>
      (await SharedPreferences.getInstance()).setString(_nameKey, name.trim());

  Future<String> _playerId() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_idKey);
    if (saved != null && saved.length >= 8) return saved;
    final rng = Random.secure();
    final id = List.generate(24, (_) => rng.nextInt(16).toRadixString(16)).join();
    await prefs.setString(_idKey, id);
    return id;
  }

  Uri _uri(String path) => Uri.parse('${baseUrl.replaceAll(RegExp(r'/+$'), '')}$path');

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } on Exception {
      throw const DuelUnavailable();
    }
    if (res.statusCode == 429) {
      throw const DuelUnavailable('Çok sık deneme yapıldı. Bir dakika bekleyip tekrar dene.');
    }
    if (res.statusCode == 400 && res.body.contains('"bad_name"')) {
      throw const DuelUnavailable('Bu takma ad kullanılamaz. Başka bir ad dene.');
    }
    return res;
  }

  @override
  Future<bool> createRoom(String code) async {
    final id = await _playerId();
    final res = await _send(() => _client.put(_uri('/v1/rooms/$code'), headers: {'X-Player': id}));
    if (res.statusCode != 200) throw const DuelUnavailable();
    return (jsonDecode(res.body) as Map)['created'] == true;
  }

  DuelLobby _lobbyOf(http.Response res) {
    if (res.statusCode == 409) {
      final error = (jsonDecode(res.body) as Map)['error'];
      throw DuelUnavailable(error == 'need_players'
          ? 'Önce bir arkadaşının odaya girmesi gerek.'
          : 'Bu yarışma dolu (en fazla 8 kişi).');
    }
    if (res.statusCode == 404) throw const DuelUnavailable('Böyle bir yarışma bulunamadı.');
    if (res.statusCode != 200) throw const DuelUnavailable();
    return DuelLobby.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  @override
  Future<DuelLobby> join(String code, String name) async {
    final id = await _playerId();
    return _lobbyOf(await _send(() => _client.post(
          _uri('/v1/rooms/$code/join'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'player': id, 'name': name}),
        )));
  }

  @override
  Future<DuelLobby> lobby(String code) async {
    final id = await _playerId();
    return _lobbyOf(await _send(() => _client.get(_uri('/v1/rooms/$code'), headers: {'X-Player': id})));
  }

  @override
  Future<DuelLobby> start(String code) async {
    final id = await _playerId();
    return _lobbyOf(await _send(() => _client.post(_uri('/v1/rooms/$code/start'), headers: {'X-Player': id})));
  }

  @override
  Future<String> offerRematch(String code, String next) async {
    final id = await _playerId();
    final res = await _send(() => _client.post(
          _uri('/v1/rooms/$code/rematch'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'player': id, 'next': next}),
        ));
    return _lobbyOf(res).next ?? next;
  }

  @override
  Future<bool> roomExists(String code) async {
    final res = await _send(() => _client.get(_uri('/v1/rooms/$code')));
    if (res.statusCode == 404) return false;
    if (res.statusCode != 200) throw const DuelUnavailable();
    return true;
  }

  List<DuelPlayer> _others(String body) {
    final results = (jsonDecode(body) as Map)['results'] as List;
    return [
      for (final r in results.cast<Map>())
        if (r['mine'] != true)
          DuelPlayer(
            name: r['name'] as String,
            correct: r['correct'] as int,
            total: r['total'] as int,
            time: Duration(milliseconds: r['millis'] as int),
            points: r['points'] as int,
            answers: [
              for (final a in (r['answers'] as List).cast<List>()) DuelAnswer.fromJson(a),
            ],
          ),
    ];
  }

  @override
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me) async {
    final id = await _playerId();
    final res = await _send(() => _client.post(
          _uri('/v1/rooms/$code/results'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'player': id,
            'name': me.name,
            'correct': me.correct,
            'total': me.total,
            'millis': me.time.inMilliseconds.clamp(1000, 3600000),
            'points': me.points,
            'answers': [for (final a in me.answers) a.toJson()],
          }),
        ));
    if (res.statusCode == 409) throw const DuelUnavailable('Bu yarışma dolu (en fazla 8 kişi).');
    if (res.statusCode != 200) throw const DuelUnavailable();
    return _others(res.body);
  }

  @override
  Future<List<DuelPlayer>> others(String code) async {
    final id = await _playerId();
    final res = await _send(() => _client.get(_uri('/v1/rooms/$code'), headers: {'X-Player': id}));
    if (res.statusCode != 200) throw const DuelUnavailable();
    return _others(res.body);
  }
}
