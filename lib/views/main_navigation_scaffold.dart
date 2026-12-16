import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/services/app_update_service.dart';
import '../core/theme/palette.dart';
import '../viewmodels/learn_viewmodel.dart';
import '../viewmodels/stats_viewmodel.dart';
import 'dictionary/dictionary_page.dart';
import 'home/home_page.dart';
import 'learn/learn_page.dart';

class MainNavigationScaffold extends StatefulWidget {
  const MainNavigationScaffold({super.key});

  @override
  State<MainNavigationScaffold> createState() => _MainNavigationScaffoldState();
}

class _MainNavigationScaffoldState extends State<MainNavigationScaffold> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LearnViewModel>().load();
      context.read<StatsViewModel>().loadStats();
      AppUpdateService.instance.checkAndPrompt(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          HomePage(onNavigateTab: (i) => setState(() => _index = i)),
          const LearnPage(),
          const DictionaryPage(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: p.hairline))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.wb_sunny_outlined),
              selectedIcon: Icon(Icons.wb_sunny_rounded),
              label: 'Bugün',
            ),
            NavigationDestination(
              icon: Icon(Icons.route_outlined),
              selectedIcon: Icon(Icons.route_rounded),
              label: 'Öğren',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book_rounded),
              label: 'Sözlük',
            ),
          ],
        ),
      ),
    );
  }
}
