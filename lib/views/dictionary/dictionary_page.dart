import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../core/utils/turkish.dart';
import '../../data/models/practice.dart';
import '../../data/models/spelling_rule_model.dart';
import '../../data/repositories/practice_builder.dart';
import '../../data/repositories/spelling_rules_repository.dart';
import '../../viewmodels/dictionary_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../components/ui.dart';
import '../learn/rule_page.dart';
import '../practice/practice_page.dart';
import 'word_detail_bottom_sheet.dart';

/// "Sözlük": search every word, read the rules, or see your own lists.
class DictionaryPage extends StatefulWidget {
  const DictionaryPage({super.key});

  @override
  State<DictionaryPage> createState() => _DictionaryPageState();
}

class _DictionaryPageState extends State<DictionaryPage> {
  int _tab = 0; // 0 words, 1 rules, 2 my lists
  final _search = TextEditingController();
  late final Future<List<SpellingRuleModel>> _rules =
      context.read<SpellingRulesRepository>().getAllRules();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final vm = context.read<DictionaryViewModel>();
      if (vm.filteredWords.isEmpty) vm.initialize();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text('Sözlük', style: t.headlineMedium),
          ),
          Padding(
            padding: pagePadding,
            child: SegmentedButton<int>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              style: _segmentStyle(context),
              segments: const [
                ButtonSegment(value: 0, label: Text('Kelimeler', maxLines: 1, softWrap: false)),
                ButtonSegment(value: 1, label: Text('Kurallar', maxLines: 1, softWrap: false)),
                ButtonSegment(value: 2, label: Text('Listelerim', maxLines: 1, softWrap: false)),
              ],
              selected: {_tab},
              onSelectionChanged: (s) => setState(() => _tab = s.first),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: switch (_tab) {
              0 => _WordsTab(search: _search),
              1 => _RulesTab(rules: _rules),
              _ => const _MyListsTab(),
            },
          ),
        ],
      ),
    );
  }

  ButtonStyle _segmentStyle(BuildContext context) {
    final p = Palette.of(context);
    return ButtonStyle(
      visualDensity: VisualDensity.compact,
      side: WidgetStateProperty.all(BorderSide(color: p.hairline)),
      backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.ink : p.surface),
      foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onInk : p.ink),
      textStyle: WidgetStateProperty.all(
          Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 13)),
    );
  }
}

class _WordsTab extends StatelessWidget {
  final TextEditingController search;
  const _WordsTab({required this.search});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DictionaryViewModel>();
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final words = vm.filteredWords;

    return Column(
      children: [
        Padding(
          padding: pagePadding,
          child: TextField(
            controller: search,
            onChanged: vm.search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Kelime ara: yalnız, herkes…',
              prefixIcon: Icon(Icons.search_rounded, color: p.inkMuted),
              suffixIcon: vm.searchQuery.isEmpty
                  ? null
                  : IconButton(
                      icon: Icon(Icons.close_rounded, color: p.inkMuted),
                      onPressed: () {
                        search.clear();
                        vm.search('');
                      },
                    ),
            ),
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
            itemCount: vm.categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              final c = vm.categories[i];
              final selected = c == vm.selectedCategory;
              return ChoiceChip(
                label: Text(c),
                selected: selected,
                labelStyle: t.bodySmall!.copyWith(
                  color: selected && !p.bold ? p.onInk : p.ink,
                  fontWeight: FontWeight.w500,
                ),
                onSelected: (_) => vm.setCategory(c),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('${words.length} kelime', style: t.bodySmall),
          ),
        ),
        Expanded(
          child: words.isEmpty && vm.searchQuery.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    '“${vm.searchQuery}” için bir şey bulamadık. Farklı bir yazımla dene.',
                    style: t.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                )
              : _WordList(words: words),
        ),
      ],
    );
  }
}

class _WordList extends StatelessWidget {
  final List words;

  /// wordId -> text shown at the right instead of the misspelling.
  final Map<String, String>? trailing;
  const _WordList({required this.words, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 32),
      itemCount: words.length,
      separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
      itemBuilder: (context, i) {
        final w = words[i];
        return InkWell(
          onTap: () => WordDetailBottomSheet.show(context, w),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(w.correct, style: AppType.serif(size: 20, color: p.ink)),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    trailing?[w.id] ?? w.primaryWrong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: trailing != null
                        ? t.bodySmall!.copyWith(color: p.inkMuted)
                        : t.bodyMedium!.copyWith(
                            color: p.inkFaint,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: p.red.withValues(alpha: 0.7),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Two personal lists: words you saved and words you got wrong.
class _MyListsTab extends StatefulWidget {
  const _MyListsTab();

  @override
  State<_MyListsTab> createState() => _MyListsTabState();
}

class _MyListsTabState extends State<_MyListsTab> {
  bool _showMistakes = false;

  Future<void> _practiceMistakes() async {
    final builder = context.read<PracticeBuilder>();
    final stats = context.read<StatsViewModel>();
    await PracticePage.open(
      context,
      kind: SessionKind.review,
      title: 'Hata listem',
      source: builder.review,
    );
    if (mounted) stats.loadStats();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<DictionaryViewModel>();
    final counts = context.watch<StatsViewModel>().stats.mistakeCounts;
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;

    final saved = vm.allWords.where((w) => vm.isFavorite(w.id)).toList();
    final mistakes = vm.allWords.where((w) => counts.containsKey(w.id)).toList()
      ..sort((a, b) {
        final c = counts[b.id]!.compareTo(counts[a.id]!);
        return c != 0 ? c : compareTr(a.correct, b.correct);
      });

    Widget chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
          label: Text(label),
          selected: selected,
          labelStyle: t.bodySmall!.copyWith(
            color: selected && !p.bold ? p.onInk : p.ink,
            fontWeight: FontWeight.w500,
          ),
          onSelected: (_) => onTap(),
        );

    final Widget body;
    if (_showMistakes) {
      if (mistakes.isEmpty) {
        body = _EmptyList(
          title: 'Hata listen boş',
          text: 'Alıştırmalarda yanlış yaptığın kelimeler burada birikir. Doğru yapınca listeden çıkar.',
        );
      } else {
        body = Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _practiceMistakes,
                  child: Text('Bu kelimeleri çalış · ${mistakes.length < 12 ? mistakes.length : 12} soru'),
                ),
              ),
            ),
            Expanded(
              child: _WordList(
                words: mistakes,
                trailing: {for (final w in mistakes) w.id: '${counts[w.id]} kez yanlış'},
              ),
            ),
          ],
        );
      }
    } else if (saved.isEmpty) {
      body = _EmptyList(
        title: 'Henüz kaydettiğin kelime yok',
        text: 'Bir kelimeyi açıp sağ üstteki işaretle buraya ekleyebilirsin.',
      );
    } else {
      body = _WordList(words: saved);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              chip('Kaydettiklerim · ${saved.length}', !_showMistakes,
                  () => setState(() => _showMistakes = false)),
              const SizedBox(width: 8),
              chip('Hata listem · ${mistakes.length}', _showMistakes,
                  () => setState(() => _showMistakes = true)),
            ],
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}

class _EmptyList extends StatelessWidget {
  final String title;
  final String text;
  const _EmptyList({required this.title, required this.text});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 40, 32, 0),
      child: Column(
        children: [
          Text(title, style: t.titleMedium),
          const SizedBox(height: 6),
          Text(text, style: t.bodyMedium, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

/// The quick-reference index: topics as headings, every rule on one line
/// with its wrong -> right pair, no cards.
class _RulesTab extends StatelessWidget {
  final Future<List<SpellingRuleModel>> rules;
  const _RulesTab({required this.rules});

  void _open(BuildContext context, SpellingRuleModel r) {
    final builder = context.read<PracticeBuilder>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => RulePage(
          rule: r,
          eyebrow: r.category,
          startLabel: 'Bu kuralı çalış',
          onStart: () async {
            await PracticePage.open(
              ctx,
              kind: SessionKind.quickChoice,
              title: r.shortTitle,
              source: () async => builder.forRule(r),
            );
            if (ctx.mounted) ctx.read<StatsViewModel>().loadStats();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    return FutureBuilder<List<SpellingRuleModel>>(
      future: rules,
      builder: (context, snap) {
        final list = snap.data ?? const <SpellingRuleModel>[];
        final children = <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text('Bir şeyi unutunca bak. Pekiştirmek için kuralın içinden çalış.',
                style: t.bodyMedium),
          ),
        ];
        String? current;
        var n = 0;
        for (final r in list) {
          if (r.category != current) {
            current = r.category;
            children.add(Padding(
              padding: const EdgeInsets.fromLTRB(20, 30, 20, 6),
              child: Row(
                children: [
                  Eyebrow(current),
                  const SizedBox(width: 12),
                  Expanded(child: Divider(color: p.hairline, height: 1)),
                ],
              ),
            ));
          }
          n++;
          children.add(InkWell(
            onTap: () => _open(context, r),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 34,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        n.toString().padLeft(2, '0'),
                        style: AppType.serif(size: 14, color: p.inkFaint, weight: FontWeight.w400),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.shortTitle, style: AppType.serif(size: 21, color: p.ink)),
                        if (r.pairWrong != null && r.pairRight != null) ...[
                          const SizedBox(height: 5),
                          RulePair(wrong: r.pairWrong!, right: r.pairRight!, size: 16),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Icon(Icons.chevron_right_rounded, size: 20, color: p.inkFaint),
                  ),
                ],
              ),
            ),
          ));
        }
        return ListView(
          padding: const EdgeInsets.only(top: 4, bottom: 32),
          children: children,
        );
      },
    );
  }
}
