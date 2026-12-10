import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/update_dialogs.dart';
import 'home_screen.dart';
import 'leaderboard_screen.dart';
import 'profile_screen.dart';
import 'statistics_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Automatic update check once per app start (Android only, silent when offline).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = AppScope.read(context);
      if (state.autoUpdateChecked) return;
      state.autoUpdateChecked = true;
      checkForUpdates(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tr;
    final canLeaderboard = AppScope.of(context).profile?.can('leaderboard') ?? true;
    final pages = <Widget>[
      const HomeScreen(),
      const StatisticsScreen(),
      if (canLeaderboard) const LeaderboardScreen(),
      const ProfileScreen(),
    ];
    final destinations = <NavigationDestination>[
      NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: t('nav_home')),
      NavigationDestination(
          icon: const Icon(Icons.bar_chart_outlined), selectedIcon: const Icon(Icons.bar_chart), label: t('nav_stats')),
      if (canLeaderboard)
        NavigationDestination(
            icon: const Icon(Icons.emoji_events_outlined), selectedIcon: const Icon(Icons.emoji_events), label: t('nav_rating')),
      NavigationDestination(icon: const Icon(Icons.person_outline), selectedIcon: const Icon(Icons.person), label: t('nav_profile')),
    ];
    final index = _index.clamp(0, pages.length - 1);
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(key: ValueKey(index), child: pages[index]),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: destinations,
        ),
      ),
    );
  }
}
