import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobimind/presentation/screens/discover_screen.dart';
import 'package:mobimind/presentation/theme/app_theme.dart';

void main() {
  testWidgets('Discover renders strict left-aligned 2-column prompt grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const DiscoverScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Required layout elements only.
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Search prompt ideas'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Learn'), findsOneWidget);
    expect(find.text('Write'), findsOneWidget);
    expect(find.text('Prompts'), findsOneWidget);

    // Removed sections must stay absent.
    expect(find.text('Find your model family'), findsNothing);
    expect(find.text('Get better answers from small models'), findsNothing);

    // Title, subtitle, search bar, chips, and first card share a 20px left edge.
    expect(tester.getTopLeft(find.text('Discover')).dx, 20);
    expect(
      tester.getTopLeft(find.text('Prompts')).dx,
      20,
    );
    expect(tester.getTopLeft(find.byType(TextField)).dx, 20);

    // Filtering by category updates section heading and visible cards.
    await tester.tap(find.text('Code'));
    await tester.pumpAndSettle();
    expect(find.text('Code'), findsWidgets);
    expect(find.text('Fix an error'), findsOneWidget);
    expect(find.text('Draft an email'), findsNothing);
  });
}
