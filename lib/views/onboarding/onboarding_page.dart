import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/palette.dart';
import '../../core/theme/type.dart';
import '../../viewmodels/onboarding_viewmodel.dart';
import '../components/ui.dart';
import '../main_navigation_scaffold.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();
  int _page = 0;

  static const _pages = [
    (
      'onboarding_1',
      'Yalnız mı, yanlız mı?',
      'Her gün yazdığımız ama emin olamadığımız kelimelerin doğrusunu, nedeniyle birlikte öğren.',
    ),
    (
      'onboarding_2',
      'Adım adım ilerle',
      'Kısa derslerle önce temel kuralları, sonra binden fazla kelimeyi sırayla öğren.',
    ),
    (
      'onboarding_3',
      'Yanlışların unutulmaz',
      'Karıştırdığın kelimeler listene eklenir, öğrenene kadar karşına çıkar.',
    ),
  ];

  Future<void> _finish() async {
    await context.read<OnboardingViewModel>().completeOnboarding();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => const MainNavigationScaffold(),
        transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final t = Theme.of(context).textTheme;
    final last = _page == _pages.length - 1;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: AnimatedOpacity(
                opacity: last ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: TextButton(
                  onPressed: last ? null : _finish,
                  child: Text('Geç', style: t.labelLarge!.copyWith(color: p.inkMuted)),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) {
                  final (image, title, body) = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      children: [
                        const Spacer(flex: 2),
                        Illustration(image, size: 240),
                        const Spacer(),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: AppType.serif(size: 32, color: p.ink, height: 1.15),
                        ),
                        const SizedBox(height: 14),
                        Text(body, textAlign: TextAlign.center, style: t.bodyLarge!.copyWith(color: p.inkMuted)),
                        const Spacer(flex: 2),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == _page ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _page ? p.ink : p.hairline,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: FilledButton(
                onPressed: last
                    ? _finish
                    : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                        ),
                child: Text(last ? 'Başlayalım' : 'İleri'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
