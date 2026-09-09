import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../viewmodels/stats_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../onboarding/onboarding_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final themeVm = context.watch<ThemeViewModel>();
    final statsVm = context.watch<StatsViewModel>();

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Ayarlar'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        children: [
          // Section 1: Appearance & Preferences
          _SectionTitle(title: 'GÖRÜNÜM & TERCİHLER', isDark: isDark),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Karanlık Mod (Dark Mode)'),
                  subtitle: const Text('Gözleri yormayan koyu tema'),
                  secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
                  value: themeVm.isDarkMode,
                  activeTrackColor: AppColors.teal,
                  onChanged: (val) {
                    themeVm.setDarkMode(val);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Ses ve Dokunsal Geri Bildirim'),
                  subtitle: const Text('Cevaplarda titreşim ve efektler'),
                  secondary: const Icon(Icons.volume_up_outlined, color: AppColors.primary),
                  value: themeVm.soundEnabled,
                  activeTrackColor: AppColors.teal,
                  onChanged: (val) {
                    themeVm.toggleSound();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Section 2: Guides & Tutorial
          _SectionTitle(title: 'ÖĞRENME & REHBER', isDark: isDark),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: ListTile(
              leading: const Icon(Icons.school_outlined, color: AppColors.primary),
              title: const Text('Tanıtım Turunu Tekrar İzle'),
              subtitle: const Text('Uygulamanın özelliklerini yeniden incele'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OnboardingPage()),
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // Section 3: Data & Reset
          _SectionTitle(title: 'VERİLER & SIFIRLAMA', isDark: isDark),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.borderDark : AppColors.borderLight,
              ),
            ),
            child: ListTile(
              leading: const Icon(Icons.restart_alt_rounded, color: AppColors.wrong),
              title: const Text('Hata Defterini Temizle'),
              subtitle: const Text('Kayıtlı tüm yanlış kelimeleri sil'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                statsVm.clearAllMistakes();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Hata defteri temizlendi.')),
                );
              },
            ),
          ),
          const SizedBox(height: 32),

          // About Section
          Center(
            child: Column(
              children: [
                Text(
                  'Yazımı Karıştırılan Kelimeler v1.0.0',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Geliştirici: Asimptot  •  TDK Uyumlu',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  final bool isDark;

  const _SectionTitle({required this.title, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}
