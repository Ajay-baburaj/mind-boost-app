import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'application/controller.dart';
import 'domain/catalog.dart';
import 'games/session.dart';
import 'ui/art.dart';
import 'ui/components.dart';
import 'ui/home.dart';
import 'ui/insights.dart';
import 'ui/workout.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: MindBoost()));
}

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      ShellRoute(
        builder: (_, state, child) =>
            AppShell(path: state.uri.path, child: child),
        routes: [
          for (final path in [
            '/',
            '/games',
            '/workout',
            '/habits',
            '/analytics',
            '/settings',
          ])
            GoRoute(
              path: path,
              pageBuilder: (_, state) => CustomTransitionPage<void>(
                key: state.pageKey,
                transitionDuration: const Duration(milliseconds: 180),
                reverseTransitionDuration: const Duration(milliseconds: 140),
                transitionsBuilder: (_, animation, _, page) =>
                    FadeTransition(opacity: animation, child: page),
                child: AppScreen(path: path),
              ),
            ),
        ],
      ),
      GoRoute(
        path: '/play/:game',
        builder: (_, state) {
          final game = Game.values
              .where((g) => g.name == state.pathParameters['game'])
              .firstOrNull;
          final raw = state.uri.queryParameters['slot'],
              slot = int.tryParse(raw ?? ''),
              day = state.uri.queryParameters['day'];
          if (game == null ||
              (raw != null &&
                  (slot == null || slot < 0 || slot >= 3 || day == null))) {
            return const MissingPage();
          }
          return GameSession(game, slot: slot, workoutDay: day);
        },
      ),
    ],
    errorBuilder: (_, _) => const MissingPage(),
  );
  ref.onDispose(router.dispose);
  return router;
});

class MindBoost extends ConsumerWidget {
  const MindBoost({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profileProvider);
    final mode = ThemeMode.values.byName(state.valueOrNull?.theme ?? 'system');
    return MaterialApp.router(
      title: 'MindBoost',
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: mode,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => state.when(
        data: (_) => child ?? const SizedBox.shrink(),
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (_, _) => Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const BrandMark(),
                    const SizedBox(height: 16),
                    const Text(
                      'Couldn’t open your saved training',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Check device storage and try again. Your existing save is preserved.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => ref.invalidate(profileProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AppScreen extends ConsumerWidget {
  const AppScreen({super.key, required this.path});
  final String path;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(profileProvider).requireValue;
    final date = ref.watch(dateProvider).valueOrNull ?? DateTime.now();
    return switch (path) {
      '/' => HomePage(data, date),
      '/games' => const GamesPage(),
      '/workout' => WorkoutPage(data, date),
      '/habits' => HabitsPage(data, date),
      '/analytics' => AnalyticsPage(data, date),
      _ => SettingsPage(data),
    };
  }
}

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.path, required this.child});
  final String path;
  final Widget child;
  static const paths = ['/', '/games', '/workout', '/habits', '/analytics'];
  @override
  Widget build(BuildContext context) {
    final settings = path == '/settings';
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        automaticallyImplyLeading: false,
        titleSpacing: 20,
        title: const Row(
          children: [
            BrandMark(),
            SizedBox(width: 9),
            Text(
              'MindBoost',
              style: TextStyle(
                fontSize: 22,
                letterSpacing: -1,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: IconButton.filledTonal(
              tooltip: settings ? 'Close settings' : 'Settings',
              onPressed: () => settings
                  ? (context.canPop() ? context.pop() : context.go('/'))
                  : context.push('/settings'),
              icon: Icon(settings ? Icons.close : Icons.tune_rounded),
            ),
          ),
        ],
        backgroundColor: context.colors.surface,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: settings
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: context.colors.outlineVariant),
                ),
              ),
              child: NavigationBar(
                selectedIndex: paths.indexOf(path).clamp(0, 4),
                onDestinationSelected: (i) => context.go(paths[i]),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard_rounded),
                    label: 'Home',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.sports_esports_outlined),
                    selectedIcon: Icon(Icons.sports_esports),
                    label: 'Games',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.timelapse_outlined),
                    label: 'Workout',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.task_alt_rounded),
                    label: 'Habits',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.bar_chart_rounded),
                    label: 'Progress',
                  ),
                ],
              ),
            ),
    );
  }
}

class MissingPage extends StatelessWidget {
  const MissingPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('This exercise could not be found.'),
          TextButton(
            onPressed: () => context.go('/games'),
            child: const Text('Open game library'),
          ),
        ],
      ),
    ),
  );
}
