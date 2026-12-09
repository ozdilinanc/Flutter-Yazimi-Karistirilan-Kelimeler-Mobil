import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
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
import 'duel_race_page.dart';
import 'duel_result_page.dart';

/// Friend quiz: everyone with the same room code answers the same ten
/// questions in their own time, then the results are compared.
class DuelPage extends StatefulWidget {
  const DuelPage({super.key});

  @override
  State<DuelPage> createState() => _DuelPageState();
}

class _DuelPageState extends State<DuelPage> {
  final _name = TextEditingController();
  bool _rematch = false;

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
    if (_name.text.trim().isNotEmpty) return false;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Önce bir takma ad yaz.')));
    return true;
  }

  bool _busy = false;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _create() async {
    if (_needName() || _busy) return;
    final repo = context.read<DuelRepository>();
    setState(() => _busy = true);
    String? code;
    try {
      for (var i = 0; i < 5 && code == null; i++) {
        final candidate = _newCode();
        if (await repo.createRoom(candidate)) code = candidate;
      }
    } on DuelUnavailable catch (e) {
      if (mounted) _say(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (code == null || !mounted) return;
    final go = await showDialog<bool>(
      context: context,
      builder: (_) => _CodeDialog(code: code!),
    );
    if (go == true && mounted) await _play(code);
  }

  Future<void> _join() async {
    if (_needName() || _busy) return;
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
    if (exists && mounted) await _play(code);
  }

  Future<void> _play(String code) async {
    final repo = context.read<DuelRepository>();
    final name = _name.text.trim();
    await repo.saveName(name);
    if (!mounted) return;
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
    _rematch = false;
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
            onRematch: () {
              _rematch = true;
              done();
            },
            onDone: done,
          ),
        ),
      ),
    );
    if (!mounted) return;
    context.read<StatsViewModel>().loadStats();
    if (_rematch) await _create();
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
            'Bir yarışma kur, kodu arkadaşına gönder. Her soru 10 saniye: doğru ve '
            'hızlı bilen puan alır. Arkadaşın sonra çözse bile cevaplarını '
            'görürsün, o da seninkileri.',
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
                : const Text('Yarışma kur'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: _busy ? null : _join, child: const Text('Kodla katıl')),
        ],
      ),
    );
  }
}

class _CodeDialog extends StatelessWidget {
  final String code;
  const _CodeDialog({required this.code});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text('Yarışma hazır'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Bu kodu arkadaşına gönder:', style: t.bodyMedium),
          const SizedBox(height: 14),
          Center(
            child: Text(
              code,
              style: AppType.serif(size: 40, color: p.ink, weight: FontWeight.w600)
                  .copyWith(letterSpacing: 6),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(
                    text: 'Yazım Ustası\'nda yarışalım! Kodum: $code'));
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(const SnackBar(content: Text('Kopyalandı.')));
              },
              child: const Text('Kodu kopyala'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Sonra')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Başla')),
      ],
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

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final code = DuelCode.normalize(_controller.text);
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
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: DuelCode.length,
        textCapitalization: TextCapitalization.characters,
        decoration: InputDecoration(hintText: 'Örn. K7MQ2X', errorText: _error, counterText: ''),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
        TextButton(onPressed: _submit, child: const Text('Başla')),
      ],
    );
  }
}
