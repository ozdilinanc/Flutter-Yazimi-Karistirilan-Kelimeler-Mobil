import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../data/models/word_model.dart';
import '../../viewmodels/dictionary_viewmodel.dart';
import '../components/ui.dart';

/// A dictionary entry: the right spelling, the usual mistakes, meaning,
/// an example and why it is written that way.
class WordDetailBottomSheet extends StatelessWidget {
  final WordModel word;
  const WordDetailBottomSheet({super.key, required this.word});

  static Future<void> show(BuildContext context, WordModel word) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WordDetailBottomSheet(word: word),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final dict = context.watch<DictionaryViewModel>();
    final fav = dict.isFavorite(word.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: Eyebrow(word.category)),
              IconButton(
                tooltip: fav ? 'Kaydedilenlerden çıkar' : 'Kaydet',
                onPressed: () => dict.toggleFavorite(word.id),
                icon: Icon(
                  fav ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                  color: fav ? p.red : p.inkMuted,
                ),
              ),
            ],
          ),
          Text(word.correct, style: AppType.serif(size: 40, color: p.ink)),
          if (word.wrongVariants.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 14,
              runSpacing: 4,
              children: [
                for (final w in word.wrongVariants)
                  Text(
                    w,
                    style: AppType.serif(
                      size: 18,
                      color: p.inkFaint,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: p.red,
                    ),
                  ),
              ],
            ),
          ],
          if (word.meaning.isNotEmpty) ...[
            const SizedBox(height: 24),
            const Eyebrow('Anlamı'),
            const SizedBox(height: 6),
            Text(word.meaning, style: t.bodyLarge),
          ],
          if (word.exampleSentence.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Eyebrow('Örnek'),
            const SizedBox(height: 6),
            Text(
              word.exampleSentence,
              style: AppType.serif(size: 18, color: p.ink, height: 1.45, style: FontStyle.italic),
            ),
          ],
          if (word.tip.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: p.sunken,
                borderRadius: BorderRadius.circular(12),
                border: Border(left: BorderSide(color: p.red, width: 3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Eyebrow('Neden böyle yazılır?', color: p.red),
                  const SizedBox(height: 6),
                  Text(word.tip, style: t.bodyLarge),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
