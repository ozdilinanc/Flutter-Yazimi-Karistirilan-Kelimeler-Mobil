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

  /// The clock the countdown reads; tests swap it.
  final DateTime Function() now;

  const DuelLobbyPage({
    super.key,
    required this.code,
    required this.name,
    required this.repository,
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

    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          Eyebrow(counting ? 'Başlıyor' : 'Oda'),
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
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.code,
                    style: AppType.serif(size: 48, color: p.ink, weight: FontWeight.w600)
                        .copyWith(letterSpacing: 6),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(
                        text: 'Yazım Ustası\'nda yarışalım! Kodum: ${widget.code}'));
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(const SnackBar(content: Text('Kopyalandı.')));
                  },
                  child: const Text('Kopyala'),
                ),
              ],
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
}
