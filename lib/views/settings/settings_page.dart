import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../data/datasources/preferences_data_source.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../components/ui.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const appVersion = '1.0.0';

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final themeVm = context.watch<ThemeViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          const Eyebrow('Görünüm'),
          const SizedBox(height: 10),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            style: ButtonStyle(
              side: WidgetStateProperty.all(BorderSide(color: p.hairline)),
              backgroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? p.ink : p.surface),
              foregroundColor: WidgetStateProperty.resolveWith(
                  (s) => s.contains(WidgetState.selected) ? p.onInk : p.ink),
            ),
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Sistem')),
              ButtonSegment(value: ThemeMode.light, label: Text('Açık')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Koyu')),
            ],
            selected: {themeVm.themeMode},
            onSelectionChanged: (s) => themeVm.setMode(s.first),
          ),
          const SizedBox(height: 32),
          const Eyebrow('Veriler'),
          const SizedBox(height: 10),
          RowGroup(children: [
            RowTile(
              title: 'İlerlemeyi sıfırla',
              subtitle: 'Dersler, istatistikler ve hata listesi silinir',
              showChevron: false,
              onTap: () => _confirmReset(context),
            ),
          ]),
          const SizedBox(height: 32),
          const Eyebrow('Hakkında'),
          const SizedBox(height: 10),
          RowGroup(children: [
            RowTile(
              title: 'Gizlilik',
              subtitle: 'Hiçbir kişisel veri toplanmaz',
              onTap: () => _showPrivacy(context),
            ),
            const RowTile(title: 'Sürüm', trailing: appVersion, showChevron: false),
          ]),
          const SizedBox(height: 20),
          Text(
            'Kelimeler ve kurallar TDK Güncel Türkçe Sözlük ile Yazım Kılavuzu esas alınarak hazırlanmıştır.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final p = Palette.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('İlerleme sıfırlansın mı?'),
        content: const Text(
            'Bitirdiğin dersler, istatistiklerin ve hata listen kalıcı olarak silinir. Bu geri alınamaz.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Vazgeç')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Sıfırla', style: TextStyle(color: p.red)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await context.read<PreferencesDataSource>().resetProgress();
    if (!context.mounted) return;
    await context.read<StatsViewModel>().loadStats();
    if (!context.mounted) return;
    await context.read<LearnViewModel>().load();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('İlerleme sıfırlandı.')));
  }

  void _showPrivacy(BuildContext context) {
    final t = Theme.of(context).textTheme;
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gizlilik', style: t.titleLarge),
            const SizedBox(height: 12),
            Text(
              'Hesap yok, reklam yok, analiz aracı yok. İlerlemen yalnızca bu cihazda saklanır ve '
              'hiçbir yere gönderilmez. Uygulama sadece yazı tiplerini indirmek için internete bağlanır. '
              'Uygulamayı silmek tüm verileri de siler.',
              style: t.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
