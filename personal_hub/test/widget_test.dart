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
}

void main() {
  testWidgets('Authenticated 5-tab navigation shell switches tabs cleanly', (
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
          habitsStreamProvider.overrideWith((_) => Stream.value(const [])),
          habitLogsStreamProvider.overrideWith((_) => Stream.value(const [])),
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
    expect(find.text('Guest mode: data not saved permanently. Sign in with Google'), findsOneWidget);

    await tester.tap(find.text('Habits'));
    await tester.pumpAndSettle();
    expect(find.text('No habits yet. Start with one small habit.'), findsOneWidget);

    await tester.tap(find.text('Money'));
    await tester.pumpAndSettle();
    expect(find.text('Spending'), findsOneWidget);
    expect(find.text('Friends'), findsOneWidget);

    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    expect(find.text('Your notes will live here.'), findsOneWidget);

    await tester.tap(find.text('Reminders'));
    await tester.pumpAndSettle();
    expect(find.text('No reminders yet. Never miss anything important.'), findsOneWidget);
  });
}
