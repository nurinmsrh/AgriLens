import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/scan/scan_screen.dart';
import '../../features/scan/preview_screen.dart';
import '../../features/scan/result_screen.dart';
import '../../features/history/history_screen.dart';
import '../../features/treatment/treatment_screen.dart';
import '../../features/treatment/treatment_detail_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/history/scan_detail_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/utama',
  redirect: (context, state) {
    if (state.uri.path == '/') return '/utama';
    return null;
  },
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return MainShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/utama',
            builder: (context, state) => const HomeScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/imbas',
            builder: (context, state) => const ScanScreen(),
            routes: [
              GoRoute(
                path: 'result',
                builder: (context, state) =>
                    ResultScreen(imagePath: state.extra as String),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/sejarah',
            builder: (context, state) => const HistoryScreen(),
            routes: [
              GoRoute(
                path: 'scan',
                builder: (context, state) =>
                    ScanDetailScreen(scanId: state.extra as int),
              ),
            ],
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/rawatan',
            builder: (context, state) => const TreatmentScreen(),
            routes: [
              GoRoute(
                path: 'case',
                builder: (context, state) =>
                    TreatmentDetailScreen(caseId: state.extra as int),
              ),
            ],
          ),
        ]),
      ],
    ),
    GoRoute(
      path: '/preview',
      builder: (context, state) =>
          PreviewScreen(imagePath: state.extra as String),
    ),
  ],
);

class MainShell extends StatelessWidget {
  final StatefulNavigationShell navigationShell;

  const MainShell({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            // Tapping Imbas always returns to the camera, so an old
            // result screen is never left behind in that tab.
            initialLocation: index == navigationShell.currentIndex ||
                index == 1 ||
                index == 2,          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Utama',
          ),
          NavigationDestination(
            icon: Icon(Icons.photo_camera_outlined),
            selectedIcon: Icon(Icons.photo_camera),
            label: 'Imbas',
          ),
          NavigationDestination(
            icon: Icon(Icons.history),
            label: 'Sejarah',
          ),
          NavigationDestination(
            icon: Icon(Icons.checklist),
            label: 'Rawatan',
          ),
        ],
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  final String title;

  const _Placeholder(this.title);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(title, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}
