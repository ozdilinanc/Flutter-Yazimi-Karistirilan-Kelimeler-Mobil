import 'package:flutter/foundation.dart';
import 'core/sound/sound_service.dart';
import 'data/repositories/duel_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/preferences_data_source.dart';
import 'data/datasources/spelling_rules_local_data_source.dart';
import 'data/datasources/word_local_data_source.dart';
import 'data/repositories/curriculum_repository.dart';
import 'data/repositories/practice_builder.dart';
import 'data/repositories/spelling_rules_repository.dart';
import 'data/repositories/stats_repository.dart';
import 'data/repositories/word_repository.dart';
import 'viewmodels/dictionary_viewmodel.dart';
import 'viewmodels/learn_viewmodel.dart';
import 'viewmodels/onboarding_viewmodel.dart';
import 'viewmodels/stats_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'viewmodels/time_attack_viewmodel.dart';
import 'views/main_navigation_scaffold.dart';
import 'views/onboarding/onboarding_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fonts ship inside the app (google_fonts/); never download them.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final family in const ['Literata', 'Inter']) {
      final text = await rootBundle.loadString('google_fonts/$family-OFL.txt');
      yield LicenseEntryWithLineBreaks(['google_fonts'], text);
    }
  });

  // Compile-time configuration (--dart-define)
  await AppConfig.init();

  // Data
  final prefs = PreferencesDataSource();
  final wordRepository = WordRepository(localDataSource: WordLocalDataSource());
  final statsRepository = StatsRepository(prefsDataSource: prefs);
  final rulesRepository =
      SpellingRulesRepository(dataSource: SpellingRulesLocalDataSource());
  final curriculumRepository = CurriculumRepository(
    wordRepository: wordRepository,
    rulesRepository: rulesRepository,
    prefs: prefs,
  );
  final practiceBuilder = PracticeBuilder(
    words: wordRepository,
    stats: statsRepository,
    curriculum: curriculumRepository,
  );

  // Settings needed before the first frame
  final themeViewModel = ThemeViewModel(prefsDataSource: prefs);
  await themeViewModel.initialize();
  await SoundService.instance.initialize();
  final onboardingViewModel = OnboardingViewModel();
  final isFirstLaunch = await onboardingViewModel.checkFirstLaunch();

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: prefs),
        Provider.value(value: wordRepository),
        Provider.value(value: statsRepository),
        Provider.value(value: rulesRepository),
        Provider.value(value: curriculumRepository),
        Provider.value(value: practiceBuilder),
        Provider<DuelRepository>.value(
          value: AppConfig.duelServer.isEmpty
              ? DemoDuelRepository()
              : HttpDuelRepository(AppConfig.duelServer),
        ),
        ChangeNotifierProvider.value(value: themeViewModel),
        ChangeNotifierProvider.value(value: onboardingViewModel),
        ChangeNotifierProvider(
          create: (_) => StatsViewModel(
            statsRepository: statsRepository,
            wordRepository: wordRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => DictionaryViewModel(
            wordRepository: wordRepository,
            statsRepository: statsRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => LearnViewModel(repository: curriculumRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => TimeAttackViewModel(
            wordRepository: wordRepository,
            statsRepository: statsRepository,
          ),
        ),
      ],
      child: YazimiKaristirilanKelimelerApp(isFirstLaunch: isFirstLaunch),
    ),
  );
}

class YazimiKaristirilanKelimelerApp extends StatelessWidget {
  final bool isFirstLaunch;

  const YazimiKaristirilanKelimelerApp({super.key, required this.isFirstLaunch});

  @override
  Widget build(BuildContext context) {
    final themeVm = context.watch<ThemeViewModel>();

    return MaterialApp(
      title: 'Yazım Ustası',
      debugShowCheckedModeBanner: false,
      theme: themeVm.isSari ? AppTheme.sariTheme : AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeVm.themeMode,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: isFirstLaunch ? const OnboardingPage() : const MainNavigationScaffold(),
    );
  }
}
