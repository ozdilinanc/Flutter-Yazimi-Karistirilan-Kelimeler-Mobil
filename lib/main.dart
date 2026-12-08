import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'data/datasources/preferences_data_source.dart';
import 'data/datasources/spelling_rules_local_data_source.dart';
import 'data/datasources/word_local_data_source.dart';
import 'data/repositories/leaderboard_repository.dart';
import 'data/repositories/online_battle_repository.dart';
import 'data/repositories/spelling_rules_repository.dart';
import 'data/repositories/stats_repository.dart';
import 'data/repositories/word_repository.dart';
import 'viewmodels/classic_quiz_viewmodel.dart';
import 'viewmodels/dictionary_viewmodel.dart';
import 'viewmodels/leaderboard_viewmodel.dart';
import 'viewmodels/onboarding_viewmodel.dart';
import 'viewmodels/online_battle_viewmodel.dart';
import 'viewmodels/spelling_rules_viewmodel.dart';
import 'viewmodels/stats_viewmodel.dart';
import 'viewmodels/theme_viewmodel.dart';
import 'viewmodels/time_attack_viewmodel.dart';
import 'viewmodels/true_false_quiz_viewmodel.dart';
import 'views/main_navigation_scaffold.dart';
import 'views/onboarding/onboarding_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Compile-time configuration (--dart-define)
  await AppConfig.init();

  // Data sources
  final wordLocalDataSource = WordLocalDataSource();
  final preferencesDataSource = PreferencesDataSource();
  final spellingRulesDataSource = SpellingRulesLocalDataSource();

  // Repositories
  final wordRepository = WordRepository(localDataSource: wordLocalDataSource);
  final statsRepository = StatsRepository(prefsDataSource: preferencesDataSource);
  final spellingRulesRepository =
      SpellingRulesRepository(dataSource: spellingRulesDataSource);
  final leaderboardRepository = LeaderboardRepository();
  final onlineBattleRepository =
      OnlineBattleRepository(wordRepository: wordRepository);

  // Initial settings load
  final themeViewModel = ThemeViewModel(prefsDataSource: preferencesDataSource);
  await themeViewModel.initialize();

  final onboardingViewModel = OnboardingViewModel();
  final isFirstLaunch = await onboardingViewModel.checkFirstLaunch();

  runApp(
    MultiProvider(
      providers: [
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
          create: (_) => SpellingRulesViewModel(
            repository: spellingRulesRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => ClassicQuizViewModel(
            wordRepository: wordRepository,
            statsRepository: statsRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => TrueFalseQuizViewModel(
            wordRepository: wordRepository,
            statsRepository: statsRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => TimeAttackViewModel(
            wordRepository: wordRepository,
            statsRepository: statsRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => OnlineBattleViewModel(
            repository: onlineBattleRepository,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => LeaderboardViewModel(
            repository: leaderboardRepository,
          ),
        ),
      ],
      child: YazimiKaristirilanKelimelerApp(isFirstLaunch: isFirstLaunch),
    ),
  );
}

class YazimiKaristirilanKelimelerApp extends StatelessWidget {
  final bool isFirstLaunch;

  const YazimiKaristirilanKelimelerApp({
    super.key,
    required this.isFirstLaunch,
  });

  @override
  Widget build(BuildContext context) {
    final themeVm = context.watch<ThemeViewModel>();

    return MaterialApp(
      title: 'Yazımı Karıştırılan Kelimeler',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeVm.themeMode,
      home: isFirstLaunch ? const OnboardingPage() : const MainNavigationScaffold(),
    );
  }
}
