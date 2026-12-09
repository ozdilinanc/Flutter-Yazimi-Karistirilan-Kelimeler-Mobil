import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/sound/sound_service.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../core/utils/turkish.dart';
import '../../data/models/duel.dart';
import '../../data/repositories/duel_repository.dart';
import '../components/ui.dart';

/// The end of a friend quiz: won, lost or a draw, with both scores.
class DuelResultPage extends StatefulWidget {
  final String code;
  final String name;
  final DuelRun run;
  final DuelRepository repository;
  final VoidCallback onRematch;
  final VoidCallback onDone;

  const DuelResultPage({
    super.key,
    required this.code,
    required this.name,
    required this.run,
    required this.repository,
    required this.onRematch,
    required this.onDone,
  });

  @override
  State<DuelResultPage> createState() => _DuelResultPageState();
}

class _DuelResultPageState extends State<DuelResultPage> {
  late final DuelPlayer _me = DuelPlayer.fromRun(widget.name, widget.run);
  late Future<List<DuelPlayer>> _others = widget.repository.submit(widget.code, _me);
  bool _played = false;
  bool _waiting = false;
  String? _rematchRoom;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(const Duration(seconds: 3), (_) => _refresh());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  /// While nobody else has finished, look again; also watch for a rematch
  /// room a friend opened. Network trouble just means trying again later.
  Future<void> _refresh() async {
    try {
      final lobby = await widget.repository.lobby(widget.code);
      if (mounted && lobby.next != _rematchRoom) setState(() => _rematchRoom = lobby.next);
    } on DuelUnavailable {
      // try again on the next tick
    }
    if (mounted && _waiting) {
      setState(() {
        _others = widget.repository.others(widget.code);
      });
    }
  }

  String _clock(Duration d) {
    final s = d.inSeconds;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  void _soundOnce(DuelVerdict v) {
    if (_played || v == DuelVerdict.draw) return;
    _played = true;
    SoundService.instance.play(v == DuelVerdict.won);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return FutureBuilder<List<DuelPlayer>>(
      future: _others,
      builder: (context, snap) {
        if (snap.hasError) {
          final message = snap.error is DuelUnavailable
              ? (snap.error as DuelUnavailable).message
              : 'Bir şeyler ters gitti.';
          return _Notice(
            title: 'Sonucun kaydedilemedi.',
            body: '$message Bağlantını kontrol edip tekrar dene.',
            action: 'Tekrar dene',
            onAction: () => setState(() {
              _others = widget.repository.submit(widget.code, _me);
            }),
            onDone: widget.onDone,
          );
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final everyone = [...snap.data!]..sort((a, b) {
            final byScore = b.points.compareTo(a.points);
            return byScore != 0 ? byScore : a.time.compareTo(b.time);
          });
        final rival = everyone.isEmpty ? null : everyone.first;
        _waiting = rival == null;
        final verdict = rival == null ? null : _me.against(rival);
        if (verdict != null) _soundOnce(verdict);

        final (headline, line, color) = switch (verdict) {
          DuelVerdict.won => (
              'Kazandın.',
              _winLine(rival!),
              p.green,
            ),
          DuelVerdict.lost => (
              'Kaybettin.',
              '${rival!.name} bu turu aldı. Rövanş için hâlâ vakit var.',
              p.red,
            ),
          DuelVerdict.draw => (
              'Berabere.',
              '${rival!.name} ile puanlar neredeyse aynı. Kıl payı.',
              p.ink,
            ),
          null => (
              'Sonucun kaydedildi.',
              'Arkadaşın bitirince sonuç burada kendiliğinden görünecek.',
              p.ink,
            ),
        };

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
                children: [
                  Eyebrow('Yarışma · ${widget.code}'),
                  const SizedBox(height: 14),
                  Text(headline,
                      style: AppType.serif(size: 52, color: color, height: 1.1)),
                  const SizedBox(height: 12),
                  Text(line, style: t.bodyLarge!.copyWith(fontSize: 17, height: 1.5)),
                  const SizedBox(height: 32),
                  _Scoreboard(
                    me: _me,
                    rival: rival,
                    verdict: verdict,
                    clock: _clock,
                  ),
                  if (widget.repository.isDemo && rival != null) ...[
                    const SizedBox(height: 10),
                    Text('Deneme rakibi: gerçek bir arkadaş değil.', style: t.bodySmall),
                  ],
                  if (rival == null) ...[
                    const SizedBox(height: 20),
                    Text('Arkadaşın bekleniyor…', style: t.bodyMedium),
                  ],
                  if (everyone.length > 1) ...[
                    const SizedBox(height: 32),
                    const Eyebrow('Sıralama'),
                    const SizedBox(height: 10),
                    _Ranking(me: _me, others: everyone, clock: _clock),
                  ],
                  if (widget.run.missedWords.isNotEmpty) ...[
                    const SizedBox(height: 36),
                    const Eyebrow('Yanıldıkların'),
                    const SizedBox(height: 10),
                    PaperCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (var i = 0; i < widget.run.missedWords.length; i++) ...[
                            if (i > 0) const Divider(indent: 20),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(widget.run.missedWords[i].correct,
                                        style: AppType.serif(size: 20, color: p.ink)),
                                  ),
                                  Text(
                                    widget.run.missedWords[i].primaryWrong,
                                    style: t.bodyMedium!.copyWith(
                                      color: p.inkFaint,
                                      decoration: TextDecoration.lineThrough,
                                      decorationColor: p.red,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                children: [
                  if (_rematchRoom != null) ...[
                    Text('Rakibin rövanş odası açtı.', style: t.bodyMedium),
                    const SizedBox(height: 8),
                  ],
                  FilledButton(
                    onPressed: widget.onRematch,
                    child: Text(_rematchRoom != null ? 'Rövanşa katıl' : 'Rövanş'),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(
                                text:
                                    'Yazım Ustası\'nda ${_me.correct}/${_me.total} yaptım. Kodum: ${widget.code}. Yenebilir misin?'));
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(const SnackBar(content: Text('Kopyalandı.')));
                          },
                          child: const Text('Sonucu kopyala'),
                        ),
                      ),
                      Expanded(
                        child: TextButton(onPressed: widget.onDone, child: const Text('Bitti')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  String _winLine(DuelPlayer rival) {
    final gap = _me.points - rival.points;
    return '${dativeOf(rival.name)} $gap puan farkla karşı çıktın.';
  }
}

/// Two scores side by side. The winner gets a thicker rule underneath.
class _Scoreboard extends StatelessWidget {
  final DuelPlayer me;
  final DuelPlayer? rival;
  final DuelVerdict? verdict;
  final String Function(Duration) clock;

  const _Scoreboard({
    required this.me,
    required this.rival,
    required this.verdict,
    required this.clock,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final cells = <Widget>[
      _Score(
        player: me,
        label: 'Sen',
        clock: clock,
        mark: switch (verdict) {
          DuelVerdict.won => p.green,
          DuelVerdict.lost => p.red,
          _ => p.ink,
        },
        fill: p.bold
            ? p.tint(switch (verdict) {
                DuelVerdict.won => 2,
                DuelVerdict.lost => 3,
                _ => 0,
              })
            : null,
      ),
      if (rival != null)
        _Score(
          player: rival!,
          label: rival!.name,
          clock: clock,
          mark: p.hairline,
          fill: p.bold ? p.tint(1) : null,
        ),
    ];
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cells.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            Expanded(child: cells[i]),
          ],
        ],
      ),
    );
  }
}

class _Score extends StatelessWidget {
  final DuelPlayer player;
  final String label;
  final String Function(Duration) clock;
  final Color mark;
  final Color? fill;

  const _Score({
    required this.player,
    required this.label,
    required this.clock,
    required this.mark,
    this.fill,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return PaperCard(
      color: fill,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Eyebrow(label),
                const SizedBox(height: 10),
                Text.rich(TextSpan(children: [
                  TextSpan(
                    text: '${player.points}',
                    style: AppType.serif(size: 46, color: p.ink, weight: FontWeight.w500),
                  ),
                ])),
                const SizedBox(height: 4),
                Text('puan · ${player.correct}/${player.total} doğru',
                    style: t.bodySmall),
              ],
            ),
          ),
          Container(height: 4, color: mark),
        ],
      ),
    );
  }
}


/// Everyone in the room, best first. The viewer's own row is marked.
class _Ranking extends StatelessWidget {
  final DuelPlayer me;
  final List<DuelPlayer> others;
  final String Function(Duration) clock;
  const _Ranking({required this.me, required this.others, required this.clock});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final rows = <(DuelPlayer, bool)>[
      (me, true),
      for (final o in others) (o, false),
    ]..sort((a, b) {
        final byScore = b.$1.points.compareTo(a.$1.points);
        return byScore != 0 ? byScore : a.$1.time.compareTo(b.$1.time);
      });
    return PaperCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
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
                      rows[i].$2 ? '${rows[i].$1.name} (sen)' : rows[i].$1.name,
                      style: AppType.serif(
                        size: 18,
                        color: p.ink,
                        weight: rows[i].$2 ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ),
                  Text('${rows[i].$1.points} puan · ${rows[i].$1.correct}/${rows[i].$1.total}',
                      style: t.bodySmall),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;
  final VoidCallback onDone;
  const _Notice({
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.serif(size: 32, color: p.ink, height: 1.2)),
          const SizedBox(height: 12),
          Text(body, style: t.bodyLarge!.copyWith(fontSize: 16, height: 1.5)),
          const Spacer(),
          FilledButton(onPressed: onAction, child: Text(action)),
          const SizedBox(height: 8),
          Center(child: TextButton(onPressed: onDone, child: const Text('Vazgeç'))),
        ],
      ),
    );
  }
}
