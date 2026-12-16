import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/utils/name_filter.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/duel.dart';
import '../../data/repositories/curriculum_repository.dart';
import '../../data/repositories/duel_repository.dart';
import '../../data/repositories/practice_builder.dart';
import '../../data/repositories/stats_repository.dart';
import '../../data/repositories/word_repository.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../components/ui.dart';
import 'duel_lobby_page.dart';
import 'duel_race_page.dart';
import 'duel_result_page.dart';

/// Friend quiz: everyone with the same room code waits in a lobby, the host
/// starts it, and all answer the same ten questions together.
class DuelPage extends StatefulWidget {
  const DuelPage({super.key});

  @override
  State<DuelPage> createState() => _DuelPageState();
}

class _DuelPageState extends State<DuelPage> {
  final _name = TextEditingController();
  String? _rematchFrom;
  DuelSeries _series = const DuelSeries.empty();

  @override
  void initState() {
    super.initState();
    context.read<DuelRepository>().savedName().then((n) {
      if (mounted && _name.text.isEmpty) _name.text = n;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _newCode() => DuelCode.generate(Random.secure().nextInt(1 << 30));

  bool _needName() {
    final name = _name.text.trim();
    final problem = name.isEmpty
        ? 'Önce bir takma ad yaz.'
        : NameFilter.isOffensive(name)
            ? 'Bu takma ad kullanılamaz. Başka bir ad dene.'
            : null;
    if (problem == null) return false;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(problem)));
    return true;
  }

  bool _busy = false;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  /// Opens a new room and waits for friends in its lobby. [rematchOf] is the
  /// room this one is a rematch of: if someone already opened the rematch
  /// room there, join that one instead of making a second.
  Future<void> _create({String? rematchOf}) async {
    if (_needName() || _busy) return;
    if (rematchOf == null) _series = const DuelSeries.empty();
    final repo = context.read<DuelRepository>();
    setState(() => _busy = true);
    String? code;
    var host = true;
    try {
      final offered = rematchOf == null ? null : (await repo.lobby(rematchOf)).next;
      if (offered != null) {
        code = offered;
        host = false;
      }
      for (var i = 0; i < 5 && code == null; i++) {
        final candidate = _newCode();
        if (await repo.createRoom(candidate)) code = candidate;
      }
      if (rematchOf != null && host && code != null) {
        final standing = await repo.offerRematch(rematchOf, code);
        if (standing != code) {
          code = standing;
          host = false;
        }
      }
    } on DuelUnavailable catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (code == null || !mounted) return;
    await _enter(code);
  }

  Future<void> _join() async {
    if (_needName() || _busy) return;
    _series = const DuelSeries.empty();
    final repo = context.read<DuelRepository>();
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _JoinDialog(),
    );
    if (code == null || !mounted) return;
    setState(() => _busy = true);
    bool exists = false;
    try {
      exists = await repo.roomExists(code);
      if (!exists && mounted) _say('Böyle bir yarışma bulunamadı. Kodu kontrol et.');
    } on DuelUnavailable catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (exists && mounted) await _enter(code);
  }

  /// Lobby first, then the race once the host has started it.
  Future<void> _enter(String code) async {
    final repo = context.read<DuelRepository>();
    final name = _name.text.trim();
    await repo.saveName(name);
    if (!mounted) return;
    final started = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DuelLobbyPage(
          code: code,
          name: name,
          repository: repo,
          series: _series.hasRounds ? _series : null,
        ),
      ),
    );
    if (started == true && mounted) await _play(code, name);
  }

  Future<void> _play(String code, String name) async {
    final repo = context.read<DuelRepository>();
    final builder = PracticeBuilder(
      words: context.read<WordRepository>(),
      stats: context.read<StatsRepository>(),
      curriculum: context.read<CurriculumRepository>(),
      random: Random(DuelCode.seedOf(code)),
    );
    final questions = await builder.forDuel();
    if (questions.isEmpty || !mounted) return;
    // Whoever scored best so far is the ghost to race, if their answers are
    // on the server. Not being able to load them only means no ghost.
    DuelPlayer? ghost;
    try {
      final before = await repo.others(code);
      for (final o in before) {
        if (o.answers.isNotEmpty && (ghost == null || o.points > ghost.points)) ghost = o;
      }
    } on DuelUnavailable {
      ghost = null;
    }
    if (!mounted) return;
    _rematchFrom = null;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => DuelRacePage(
          code: code,
          questions: questions,
          ghost: ghost,
          resultBuilder: (ctx, run, done) => DuelResultPage(
            code: code,
            name: name,
            run: run,
            repository: repo,
            series: _series.hasRounds ? _series : null,
            onRecordRound: (me, rivals) => _series = _series.recordRound(me, rivals),
            onRematch: () {
              _rematchFrom = code;
              done();
            },
            onDone: done,
          ),
        ),
      ),
    );
    if (!mounted) return;
    context.read<StatsViewModel>().loadStats();
    final again = _rematchFrom;
    if (again != null) await _create(rematchOf: again);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final demo = context.read<DuelRepository>().isDemo;
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        children: [
          const Eyebrow('Arkadaşla yarış'),
          const SizedBox(height: 14),
          Text('Aynı 10 soru.\nKim daha çok bilecek?',
              style: AppType.serif(size: 32, color: p.ink, height: 1.2)),
          const SizedBox(height: 16),
          Text(
            'Bir oda kur, kodu arkadaşına gönder. O girince yarışı sen başlatırsın '
            've ikiniz aynı anda başlarsınız. Her soru 10 saniye: doğru ve hızlı '
            'bilen puan alır.',
            style: t.bodyLarge!.copyWith(fontSize: 16, height: 1.55),
          ),
          if (demo) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 4, 0, 4),
              decoration: BoxDecoration(
                border: Border(left: BorderSide(color: p.red, width: 3)),
              ),
              child: Text(
                'Deneme sürümü: rakip şimdilik uygulamanın kendisi. '
                'Arkadaşlarınla gerçek yarışma, sunucu bağlanınca açılacak.',
                style: t.bodyMedium!.copyWith(height: 1.5),
              ),
            ),
          ],
          const SizedBox(height: 32),
          const Eyebrow('Takma adın'),
          const SizedBox(height: 10),
          TextField(
            controller: _name,
            maxLength: 16,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(hintText: 'Örn. Deniz', counterText: ''),
          ),
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _busy ? null : _create,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  )
                : const Text('Oda kur'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _busy ? null : _join, child: const Text('Kodla katıl')),
        ],
      ),
    );
  }
}

class _JoinDialog extends StatefulWidget {
  const _JoinDialog();

  @override
  State<_JoinDialog> createState() => _JoinDialogState();
}

class _JoinDialogState extends State<_JoinDialog> {
  final _controller = TextEditingController();
  String? _error;
  String? _clipboardCode;

  @override
  void initState() {
    super.initState();
    _checkClipboard();
  }

  Future<void> _checkClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text;
      if (text == null || !mounted) return;
      final code = DuelCode.extract(text);
      if (code != null) setState(() => _clipboardCode = code);
    } on Exception {
      // Clipboard may be unavailable on some platforms/tests; ignore.
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    if (value.length > DuelCode.length) {
      final extracted = DuelCode.extract(value);
      if (extracted != null) {
        _controller.value = TextEditingValue(
          text: extracted,
          selection: TextSelection.collapsed(offset: extracted.length),
        );
        if (_error != null) setState(() => _error = null);
        return;
      }
    }
    if (_error != null) setState(() => _error = null);
  }

  void _submit() {
    final code = DuelCode.extract(_controller.text);
    if (code == null) {
      setState(() => _error = 'Kod 6 harf ya da rakamdan oluşur.');
      return;
    }
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kodla katıl'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(hintText: 'Örn. K7MQ2X', errorText: _error),
            onChanged: _onChanged,
            onSubmitted: (_) => _submit(),
          ),
          if (_clipboardCode != null) ...[
            const SizedBox(height: 12),
            ActionChip(
              avatar: const Icon(Icons.content_paste_rounded, size: 16),
              label: Text('Panodan yapıştır: $_clipboardCode'),
              onPressed: () {
                final code = _clipboardCode!;
                _controller.value = TextEditingValue(
                  text: code,
                  selection: TextSelection.collapsed(offset: code.length),
                );
                setState(() => _error = null);
              },
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(onPressed: _submit, child: const Text('Başla')),
      ],
    );
  }
}
