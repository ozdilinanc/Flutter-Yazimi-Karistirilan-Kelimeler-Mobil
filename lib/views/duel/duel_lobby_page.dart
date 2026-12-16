import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/duel.dart';
import '../../data/repositories/duel_repository.dart';
import '../components/ui.dart';

/// The room before the race. Everyone who has the code waits here; the host
/// starts it and the server fixes the moment, so all phones count down
/// together. Pops `true` when the race should begin, `null` if the player
/// leaves.
class DuelLobbyPage extends StatefulWidget {
  final String code;
  final String name;
  final DuelRepository repository;
  final DuelSeries? series;

  /// The clock the countdown reads; tests swap it.
  final DateTime Function() now;

  const DuelLobbyPage({
    super.key,
    required this.code,
    required this.name,
    required this.repository,
    this.series,
    this.now = DateTime.now,
  });

  @override
  State<DuelLobbyPage> createState() => _DuelLobbyPageState();
}

class _DuelLobbyPageState extends State<DuelLobbyPage> {
  static const _pollEvery = Duration(milliseconds: 1500);

  DuelLobby? _lobby;
  String? _error;
  bool _starting = false;
  int _failures = 0;
  DateTime? _startAt;
  Timer? _poll;
  Timer? _tick;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _enter();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _enter() async {
    try {
      _apply(await widget.repository.join(widget.code, widget.name));
      _poll = Timer.periodic(_pollEvery, (_) => _refresh());
    } on DuelUnavailable catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _refresh() async {
    try {
      final lobby = await widget.repository.lobby(widget.code);
      _failures = 0;
      _apply(lobby);
    } on DuelUnavailable {
      if (mounted) setState(() => _failures++);
    }
  }

  void _apply(DuelLobby lobby) {
    if (!mounted || _left) return;
    final startIn = lobby.startIn;
    setState(() => _lobby = lobby);
    if (startIn == null || _startAt != null) return;
    _startAt = widget.now().add(startIn);
    _poll?.cancel();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) => _countdown());
    _countdown();
  }

  void _countdown() {
    if (!mounted || _left) return;
    if (!_startAt!.isAfter(widget.now())) {
      _left = true;
      _tick?.cancel();
      Navigator.of(context).pop(true);
    } else {
      setState(() {});
    }
  }

  Future<void> _start() async {
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      _apply(await widget.repository.start(widget.code));
    } on DuelUnavailable catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  void _copyCode() {
    Clipboard.setData(ClipboardData(text: widget.code));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Oda kodu kopyalandı.')));
  }

  void _copyInvite() {
    Clipboard.setData(ClipboardData(
        text: 'Doğru Yazım\'da yarışalım! Oda kodu: ${widget.code}'));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Davet mesajı kopyalandı.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final lobby = _lobby;
    final counting = _startAt != null;
    final seconds = counting
        ? (_startAt!.difference(widget.now()).inMilliseconds / 1000).ceil().clamp(0, 99)
        : 0;
    final canStart = lobby != null && lobby.isHost && lobby.players.length >= 2 && !counting;
    final series = widget.series;
    final isRematch = series != null && series.hasRounds;

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Eyebrow(counting
              ? 'Başlıyor'
              : isRematch
                  ? 'Rövanş · ${series.nextRoundNumber}. Tur'
                  : 'Oda'),
          const SizedBox(height: 14),
          if (counting) ...[
            const SizedBox(height: 40),
            Center(
              child: Text(
                seconds > 0 ? '$seconds' : 'Hazır',
                style: AppType.serif(size: 120, color: p.ink, height: 1),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text('10 soru, her biri 10 saniye.', style: t.bodyLarge),
            ),
          ] else if (isRematch) ...[
            Text(_rematchHeadline(series),
                style: AppType.serif(size: 32, color: p.ink, height: 1.2)),
            const SizedBox(height: 16),
            _SeriesScoreboard(series: series),
            const SizedBox(height: 28),
            Eyebrow('Rövanşa hazır${lobby == null ? '' : ' · ${lobby.players.length}'}'),
            const SizedBox(height: 10),
            if (lobby == null && _error == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (lobby != null)
              _RematchPlayersCard(
                lobby: lobby,
                myName: widget.name,
                series: series,
              ),
            const SizedBox(height: 16),
            PaperCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _copyCode,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Text(
                          'Oda kodu · ${widget.code}',
                          style: t.bodyMedium!.copyWith(
                            color: p.ink,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _copyCode,
                    child: const Text('Kodu kopyala'),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: t.bodyMedium!.copyWith(color: p.red)),
            ] else if (_failures >= 2) ...[
              const SizedBox(height: 14),
              Text('Bağlantı koptu, tekrar deniyorum…', style: t.bodyMedium),
            ],
            const SizedBox(height: 28),
            if (lobby != null && lobby.isHost)
              FilledButton(
                onPressed: canStart && !_starting ? _start : null,
                child: _starting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : Text(canStart
                        ? '${series.nextRoundNumber}. Turu başlat'
                        : 'Rakibin rövanşa katılması bekleniyor…'),
              )
            else if (lobby != null)
              Center(
                child: Text(
                  'Oda sahibi ${series.nextRoundNumber}. turu başlatınca başlayacak…',
                  style: t.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _copyCode,
                    child: Text(
                      widget.code,
                      style: AppType.serif(size: 48, color: p.ink, weight: FontWeight.w600)
                          .copyWith(letterSpacing: 6),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _copyCode,
                  child: const Text('Kodu kopyala'),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _copyInvite,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.share_outlined, size: 16),
                label: const Text('Davet mesajı kopyala'),
              ),
            ),
            const SizedBox(height: 8),
            if (lobby != null)
              Text(
                lobby.isHost
                    ? 'Bu kodu arkadaşına gönder. O girince yarışı sen başlatırsın.'
                    : 'Oda sahibi başlatınca hepiniz aynı anda başlarsınız.',
                style: t.bodyLarge!.copyWith(fontSize: 16, height: 1.5),
              ),
            const SizedBox(height: 32),
            Eyebrow('Odadakiler${lobby == null ? '' : ' · ${lobby.players.length}'}'),
            const SizedBox(height: 10),
            if (lobby == null && _error == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (lobby != null)
              PaperCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < lobby.players.length; i++) ...[
                      if (i > 0) const Divider(indent: 20),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(lobby.players[i],
                                  style: AppType.serif(size: 20, color: p.ink)),
                            ),
                            if (lobby.players[i] == widget.name)
                              Text('sen', style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 14),
              Text(_error!, style: t.bodyMedium!.copyWith(color: p.red)),
            ] else if (_failures >= 2) ...[
              const SizedBox(height: 14),
              Text('Bağlantı koptu, tekrar deniyorum…', style: t.bodyMedium),
            ],
            const SizedBox(height: 28),
            if (lobby != null && lobby.isHost)
              FilledButton(
                onPressed: canStart && !_starting ? _start : null,
                child: _starting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : Text(canStart ? 'Başlat' : 'Arkadaşın bekleniyor…'),
              )
            else if (lobby != null)
              Center(child: Text('Oda sahibi bekleniyor…', style: t.bodyMedium)),
          ],
        ],
      ),
    );
  }

  String _rematchHeadline(DuelSeries series) {
    if (!series.isHeadToHead) return 'Seri devam ediyor.';
    final me = series.me;
    final rival = series.topRival;
    if (me == null || rival == null) return 'Seri devam ediyor.';
    if (me.wins > rival.wins) return 'Öndesin.';
    if (me.wins < rival.wins) return 'Geridesin.';
    return 'Skor eşit.';
  }
}

class _SeriesScoreboard extends StatelessWidget {
  final DuelSeries series;
  const _SeriesScoreboard({required this.series});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    if (series.isHeadToHead && series.me != null && series.topRival != null) {
      final me = series.me!;
      final rival = series.topRival!;
      final meColor = me.wins > rival.wins
          ? p.green
          : me.wins < rival.wins
              ? p.red
              : p.ink;
      return PaperCard(
        color: p.bold ? p.tint(0) : null,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Sen'),
                      const SizedBox(height: 6),
                      Text('${me.wins}',
                          style: AppType.serif(size: 52, color: meColor, weight: FontWeight.w600)),
                      Text('${me.totalPoints} puan', style: t.bodySmall),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('—', style: AppType.serif(size: 32, color: p.inkFaint)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Eyebrow(rival.name),
                      const SizedBox(height: 6),
                      Text('${rival.wins}',
                          style: AppType.serif(size: 52, color: p.ink, weight: FontWeight.w600)),
                      Text('${rival.totalPoints} puan', style: t.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: p.hairline),
            const SizedBox(height: 10),
            Text('${series.roundsPlayed} tur oynandı', style: t.bodySmall),
          ],
        ),
      );
    }

    return PaperCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < series.standings.length; i++) ...[
            if (i > 0) const Divider(indent: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  SizedBox(
                    width: 28,
                    child: Text('${i + 1}', style: AppType.serif(size: 20, color: p.inkFaint)),
                  ),
                  Expanded(
                    child: Text(
                      series.standings[i].isMe
                          ? '${series.standings[i].name} (sen)'
                          : series.standings[i].name,
                      style: AppType.serif(
                        size: 18,
                        color: p.ink,
                        weight: series.standings[i].isMe ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  Text(
                    '${series.standings[i].wins} galibiyet · ${series.standings[i].totalPoints} puan',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RematchPlayersCard extends StatelessWidget {
  final DuelLobby lobby;
  final String myName;
  final DuelSeries series;
  const _RematchPlayersCard({
    required this.lobby,
    required this.myName,
    required this.series,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final joinedLower = {for (final n in lobby.players) n.toLowerCase()};
    final waiting = [
      for (final s in series.standings)
        if (!s.isMe && !joinedLower.contains(s.name.toLowerCase())) s.name,
    ];

    return PaperCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < lobby.players.length; i++) ...[
            if (i > 0) const Divider(indent: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, size: 18, color: p.green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(lobby.players[i], style: AppType.serif(size: 20, color: p.ink)),
                  ),
                  Text(
                    lobby.players[i] == myName ? 'sen · hazır' : 'hazır',
                    style: t.bodySmall!.copyWith(color: p.green),
                  ),
                ],
              ),
            ),
          ],
          for (final name in waiting) ...[
            if (lobby.players.isNotEmpty || waiting.indexOf(name) > 0) const Divider(indent: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                children: [
                  Icon(Icons.hourglass_top_rounded, size: 18, color: p.inkFaint),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(name, style: AppType.serif(size: 20, color: p.inkFaint)),
                  ),
                  Text('bekleniyor…', style: t.bodySmall!.copyWith(color: p.inkFaint)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
