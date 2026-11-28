import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yuikal/main.dart';

void main() {
  testWidgets('Home screen shows all sections and tabs switch', (tester) async {
    // A normal phone width.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const YuikalApp());

    for (final text in [
      'Your Anime World, Connected.',
      'Trending Anime',
      'Ongoing Anime',
      'Upcoming Anime',
      'Recently Updated',
      'Home',
      'Search',
      'Watchlist',
      'Profile',
    ]) {
      expect(find.text(text), findsOneWidget);
    }

    await tester.tap(find.text('+ Watchlist').first);
    await tester.pump();
    expect(find.text('✓ Added'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Profile screen is coming soon'), findsOneWidget);
  });
}
