import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/bottom_nav.dart';
import 'home_screen.dart';

/// Holds the fixed bottom bar and switches the screen above it.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  static const _screens = [
    HomeScreen(),
    _ComingSoon('Search'),
    _ComingSoon('Watchlist'),
    _ComingSoon('Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // All tabs stay alive (Home keeps its scroll position); only the
          // selected one is visible and touchable.
          for (var i = 0; i < _screens.length; i++)
            IgnorePointer(
              ignoring: i != _tab,
              child: ExcludeSemantics(
                excluding: i != _tab,
                child: ExcludeFocus(
                  excluding: i != _tab,
                  child: AnimatedOpacity(
                    opacity: i == _tab ? 1 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: SizedBox.expand(child: _screens[i]),
                  ),
                ),
              ),
            ),
        ],
      ),
      bottomNavigationBar: BottomNav(
        selected: _tab,
        onSelected: (index) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _tab = index);
        },
      ),
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon(this.name);

  final String name;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$name screen is coming soon',
        style: const TextStyle(color: AppColors.mutedText),
      ),
    );
  }
}
