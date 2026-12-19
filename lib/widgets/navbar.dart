import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:ikigai/providers/scroll_to_top_provider.dart';

class Navbar extends ConsumerWidget {
  final Widget child;

  const Navbar({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final selectedIndex = _getSelectedIndex(context);

    return Scaffold(
      // Displays the currently selected screen.
      body: child,

      // Provides navigation between the main screens.
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (int index) {
          // Scrolls to the top when the current destination is tapped again.
          if (index == selectedIndex) {
            ref.read(scrollToTopProvider).scrollToTop(index);
            return;
          }

          switch (index) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/skills');
              break;
            case 2:
              context.go('/quests');
              break;
            case 3:
              context.go('/character');
              break;
          }
        },

        // Uses the app theme for navigation styling.
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.secondaryContainer,
        elevation: 0,

        // Main navigation destinations.
        destinations: const [
          NavigationDestination(
            selectedIcon: Icon(Icons.home),
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.auto_awesome),
            icon: Icon(Icons.auto_awesome_outlined),
            label: 'Skills',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.assignment),
            icon: Icon(Icons.assignment_outlined),
            label: 'Quests',
          ),
          NavigationDestination(
            selectedIcon: Icon(Icons.person),
            icon: Icon(Icons.person_outline),
            label: 'You',
          ),
        ],
      ),
    );
  }

  // Determines the selected destination based on the current route.
  int _getSelectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;

    if (location == '/skills') return 1;

    if (location == '/quests' || location.startsWith('/new-quest')) {
      return 2;
    }

    if (location == '/character') return 3;

    return 0;
  }
}
