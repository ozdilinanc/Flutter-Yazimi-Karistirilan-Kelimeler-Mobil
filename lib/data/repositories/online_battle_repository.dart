import 'dart:async';
import 'dart:math';
import '../../core/network/api_endpoints.dart';
import '../models/online_game_model.dart';
import 'word_repository.dart';

class OnlineBattleRepository {
  final WordRepository wordRepository;
  final String hubUrl;
  final Random _random = Random();

  OnlineBattleRepository({
    required this.wordRepository,
    String? hubUrl,
  }) : hubUrl = hubUrl ?? ApiEndpoints.signalRHub;

  // In production with .NET backend, we will use HubConnection from signalr_netcore package:
  // final HubConnection _hubConnection = HubConnectionBuilder().withUrl(ApiEndpoints.signalRHub).build();

  Future<OnlineMatchSession> findMatch({required String playerName}) async {
    // Simulated matchmaking search (or SignalR invoke("JoinQueue"))
    await Future.delayed(const Duration(seconds: 2));

    final opponentNames = ['KelimeUstasi', 'YazımAvcısı', 'KitapKurdu', 'TDKSever'];
    final opponentName = opponentNames[_random.nextInt(opponentNames.length)];

    final words = await wordRepository.getAllWords();
    final shuffled = List.from(words)..shuffle(_random);
    final selectedWords = shuffled.take(5).toList();

    final rounds = <OnlineRound>[];
    for (int i = 0; i < selectedWords.length; i++) {
      final w = selectedWords[i];
      final isCorrectFirst = _random.nextBool();
      rounds.add(
        OnlineRound(
          roundIndex: i,
          totalRounds: selectedWords.length,
          word: w,
          options: isCorrectFirst
              ? [w.correct, w.primaryWrong]
              : [w.primaryWrong, w.correct],
          correctOptionIndex: isCorrectFirst ? 0 : 1,
          timeLimitSeconds: 8,
        ),
      );
    }

    return OnlineMatchSession(
      matchId: 'match_${DateTime.now().millisecondsSinceEpoch}',
      me: OnlinePlayer(
        id: 'me',
        displayName: playerName.isEmpty ? 'Ben' : playerName,
      ),
      opponent: OnlinePlayer(
        id: 'opponent_bot',
        displayName: opponentName,
      ),
      rounds: rounds,
      currentRoundIndex: 0,
      status: OnlineMatchStatus.matched,
    );
  }
}
