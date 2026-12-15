import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../core/sound/sound_service.dart';
import '../../data/datasources/preferences_data_source.dart';
import '../../viewmodels/learn_viewmodel.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../components/ui.dart';

class _SoundToggle extends StatefulWidget {
  const _SoundToggle();

  @override
  State<_SoundToggle> createState() => _SoundToggleState();
}

class _SoundToggleState extends State<_SoundToggle> {
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return RowGroup(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ses efektleri', style: t.titleMedium),
                  const SizedBox(height: 2),
                  Text('Doğru ve yanlış cevapta kısa bir ses', style: t.bodySmall),
                ],
              ),
            ),
            Switch(
              value: SoundService.instance.enabled,
              onChanged: (v) async {
                await SoundService.instance.setEnabled(v);
                if (mounted) setState(() {});
              },
            ),
          ],
        ),
      ),
    ]);
  }
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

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
          SegmentedButton<AppearanceChoice>(
            showSelectedIcon: false,
            style: ButtonStyle(
              side: WidgetStateProperty.all(
                  BorderSide(color: p.hairline, width: p.bold ? 2 : 1)),
              backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected)
                  ? (p.bold ? p.accent : p.ink)
                  : p.surface),
              foregroundColor: WidgetStateProperty.resolveWith((s) =>
                  s.contains(WidgetState.selected) && !p.bold ? p.onInk : p.ink),
            ),
            segments: const [
              ButtonSegment(value: AppearanceChoice.system, label: Text('Sistem')),
              ButtonSegment(value: AppearanceChoice.light, label: Text('Açık')),
              ButtonSegment(value: AppearanceChoice.dark, label: Text('Koyu')),
              ButtonSegment(value: AppearanceChoice.sari, label: Text('Sarı')),
            ],
            selected: {themeVm.choice},
            onSelectionChanged: (s) => themeVm.setChoice(s.first),
          ),
          const SizedBox(height: 32),
          const Eyebrow('Ses'),
          const SizedBox(height: 10),
          const _SoundToggle(),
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
              subtitle: 'Hesap yok, reklam yok, ilerlemen cihazında',
              onTap: () => _showPrivacy(context),
            ),
            FutureBuilder<PackageInfo>(
              future: PackageInfo.fromPlatform(),
              builder: (_, snap) => RowTile(
                title: 'Sürüm',
                trailing: snap.data?.version ?? '',
                showChevron: false,
              ),
            ),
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
              'Hesap yok, reklam yok, analiz aracı yok. Derslerin, istatistiklerin ve hata listen '
              'yalnızca bu cihazda saklanır.\n\n'
              'Arkadaşla yarışta takma adın, rastgele bir oyuncu kimliği ve yarış sonucun sunucuya '
              'gönderilir; takma adını ve sonucunu yalnızca oda kodunu bilenler görür. Odalar 14 gün '
              'sonra kendiliğinden silinir. Bu özelliği kullanmazsan uygulama internete bağlanmaz.\n\n'
              'Uygulamayı silmek cihazdaki tüm verileri de siler.',
              style: t.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}
