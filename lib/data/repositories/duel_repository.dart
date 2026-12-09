import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/duel.dart';

/// Where friend-quiz results live. A real backend plugs in here: submit my
/// result for a room code, get back whoever else has finished it.
abstract class DuelRepository {
  /// True while results come from a stand-in opponent, not real friends.
  bool get isDemo;

  Future<String> savedName();
  Future<void> saveName(String name);

  /// Stores my result and returns the other players' results for [code].
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me);
}

/// No server yet: the opponent is generated from the room code, so the
/// screens can be tried alone. Clearly labelled in the UI.
class DemoDuelRepository implements DuelRepository {
  static const _nameKey = 'duel_name_v1';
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
  Future<List<DuelPlayer>> submit(String code, DuelPlayer me) async {
    final rng = Random(DuelCode.seedOf(code) ^ 0x5bd1e995);
    final total = me.total;
    final correct = (total * 0.5).round() + rng.nextInt((total * 0.5).round() + 1);
    return [
      DuelPlayer(
        name: _opponents[rng.nextInt(_opponents.length)],
        correct: correct.clamp(0, total),
        total: total,
        time: Duration(seconds: 35 + rng.nextInt(50)),
      ),
    ];
  }
}
