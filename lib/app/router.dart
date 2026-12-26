import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/providers/journal_providers.dart';
import '../features/calendar/calendar_page.dart';
import '../features/composer/composer_page.dart';
import '../features/footprint/footprint_page.dart';
import '../features/profile/profile_page.dart';
import '../features/stream/stream_page.dart';
import '../features/timeline/timeline_page.dart';
import '../shared/widgets/app_bottom_bar.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return _AppShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => const _HomeTabSwitcher(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/footprint',
                builder: (context, state) => const FootprintPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => const ProfilePage(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

class _HomeTabSwitcher extends ConsumerWidget {
  const _HomeTabSwitcher();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTimeline = ref.watch(isTimelineViewProvider);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: isTimeline
          ? const TimelinePage(key: ValueKey('timeline'))
          : const StreamPage(key: ValueKey('stream')),
    );
  }
}

class _AppShellScaffold extends StatelessWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: AppBottomBar(
        currentIndex: navigationShell.currentIndex,
        onTabSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        onComposeTap: () => ComposerPage.open(context),
      ),
    );
  }
}
