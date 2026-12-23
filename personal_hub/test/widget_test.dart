import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_hub/app.dart';
import 'package:personal_hub/features/auth/data/auth_repository.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/presentation/providers/friends_providers.dart';
import 'package:personal_hub/features/habits/presentation/providers/habits_providers.dart';
import 'package:personal_hub/features/money/presentation/providers/money_providers.dart';
import 'package:personal_hub/features/notes/presentation/providers/notes_providers.dart';
import 'package:personal_hub/features/reminders/presentation/providers/reminders_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/data/settings_repository.dart';
import 'package:personal_hub/features/settings/presentation/providers/settings_providers.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockUser extends Mock implements User {}

class _FakeSettingsRepository implements SettingsRepository {
  @override
  Stream<ProfileSnapshot> watchProfile(String uid) => Stream.value(
        const ProfileSnapshot(
          profile: UserProfile(uid: 'u1', displayName: 'Guest', email: ''),
          isOfflineOrPending: false,
        ),
      );

  @override
  Future<void> updateSettings(String uid, UserSettings settings) async {}

  @override
  Future<void> updateOpeningBalancePaise(String uid, int openingBalancePaise) async {}

  @override
  Future<void> updateMonthlyBudgetPaise(String uid, int? monthlyBudgetPaise) async {}
}

void main() {
  testWidgets('Authenticated V2 5-entry bottom navigation switches cleanly', (
    tester,
  ) async {
    final mockAuth = _MockAuthRepository();
    final mockUser = _MockUser();
    when(() => mockUser.uid).thenReturn('u1');
    when(() => mockUser.displayName).thenReturn('Guest');
    when(() => mockUser.email).thenReturn('');
    when(() => mockUser.photoURL).thenReturn(null);
    when(() => mockUser.isAnonymous).thenReturn(true);
    when(() => mockAuth.authStateChanges()).thenAnswer((_) => Stream.value(mockUser));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository()),
          schemaMigrationEffectProvider.overrideWith((_) async => false),
          habitsStreamProvider.overrideWith((_) => Stream.value(const [])),
          habitLogsStreamProvider.overrideWith((_) => Stream.value(const [])),
          accountsStreamProvider.overrideWith((_) => Stream.value(const [])),
          categoriesStreamProvider.overrideWith((_) => Stream.value(const [])),
          transactionsStreamProvider.overrideWith((_) => Stream.value(const [])),
          friendsStreamProvider.overrideWith((_) => Stream.value(const [])),
          friendEntriesStreamProvider.overrideWith((_) => Stream.value(const [])),
          notesStreamProvider.overrideWith((_) => Stream.value(const [])),
          remindersStreamProvider.overrideWith((_) => Stream.value(const [])),
          reminderSyncEffectProvider.overrideWithValue(null),
        ],
        child: const PersonalHubApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Habits'), findsOneWidget);
    expect(find.text('Money'), findsOneWidget);
    expect(find.text('Friends'), findsWidgets);
    expect(find.text('More'), findsOneWidget);
    expect(
      find.text(
        'Guest mode. Data is stored only on this phone and can be lost. Sign in with Google to keep it.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Habits').last);
    await tester.pumpAndSettle();
    expect(find.text('No habits yet. Add one to start tracking daily.'), findsOneWidget);

    await tester.tap(find.text('Money').last);
    await tester.pumpAndSettle();
    expect(find.text('Records'), findsOneWidget);
    expect(find.text('Analysis'), findsOneWidget);
    expect(find.text('Budgets'), findsOneWidget);
    expect(find.text('Accounts'), findsOneWidget);
    expect(find.text('Categories'), findsOneWidget);

    await tester.tap(find.text('Friends').last);
    await tester.pumpAndSettle();
    expect(find.text('No friends added yet.'), findsOneWidget);

    await tester.tap(find.text('More').last);
    await tester.pumpAndSettle();
    expect(find.text('Import and export'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);
    expect(find.text('Terms and conditions'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
  });
}
