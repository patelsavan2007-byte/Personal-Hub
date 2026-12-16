import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/app.dart';

void main() {
  testWidgets('Bottom navigation renders 5 tabs and switches between them', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: PersonalHubApp()));
    await tester.pumpAndSettle();

    // Verify all 5 bottom navigation labels are visible.
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);

    // Switch to Habits tab.
    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    expect(find.text('No habits yet. Start with one small habit.'), findsOneWidget);

    // Switch to Money tab and verify Spending | Friends segmented control.
    await tester.tap(find.text('Money'));
    await tester.pumpAndSettle();
    expect(find.text('Spending'), findsOneWidget);
    expect(find.text('Friends'), findsOneWidget);
  });
}
