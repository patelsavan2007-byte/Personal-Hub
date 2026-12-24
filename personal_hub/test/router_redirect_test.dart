import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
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
import 'package:personal_hub/router.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockUser extends Mock implements User {}

class _FakeSettingsRepository implements SettingsRepository {
  _FakeSettingsRepository(this._profile);
  final UserProfile? _profile;

  @override
  Stream<ProfileSnapshot> watchProfile(String uid) => Stream.value(
        ProfileSnapshot(profile: _profile, isOfflineOrPending: false),
      );

  @override
  Future<void> updateSettings(String uid, UserSettings settings) async {}

  @override
  Future<void> updateOpeningBalancePaise(String uid, int openingBalancePaise) async {}

  @override
  Future<void> updateMonthlyBudgetPaise(String uid, int? monthlyBudgetPaise) async {}
}

void main() {
  test('computeAuthRedirect routes loading -> /splash, out -> /login, in -> /home', () {
    expect(
      computeAuthRedirect(location: '/home', isAuthLoading: true, isAuthenticated: false),
      '/splash',
    );
    expect(
      computeAuthRedirect(location: '/home', isAuthLoading: false, isAuthenticated: false),
      '/login',
    );
    expect(
      computeAuthRedirect(location: '/login', isAuthLoading: false, isAuthenticated: true),
      '/home',
    );
  });

  testWidgets('Login screen uses factual V2 copy and avoids forbidden slogan', (
    tester,
  ) async {
    final mockAuth = _MockAuthRepository();
    when(() => mockAuth.authStateChanges()).thenAnswer((_) => Stream.value(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          settingsRepositoryProvider.overrideWithValue(_FakeSettingsRepository(null)),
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

    expect(find.text('Habits, money, notes and reminders'), findsOneWidget);
    expect(find.text('Your life, in one place'), findsNothing);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('Router guard sends signed-in user to Home', (tester) async {
    final mockAuth = _MockAuthRepository();
    final mockUser = _MockUser();
    when(() => mockUser.uid).thenReturn('u1');
    when(() => mockUser.displayName).thenReturn('Savan Patel');
    when(() => mockUser.email).thenReturn('savan@example.com');
    when(() => mockUser.photoURL).thenReturn(null);
    when(() => mockUser.isAnonymous).thenReturn(false);
    when(() => mockAuth.authStateChanges()).thenAnswer((_) => Stream.value(mockUser));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(mockAuth),
          firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          settingsRepositoryProvider.overrideWithValue(
            _FakeSettingsRepository(
              const UserProfile(uid: 'u1', displayName: 'Savan Patel', email: 'savan@example.com'),
            ),
          ),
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

    expect(find.textContaining('Savan'), findsOneWidget);
    expect(find.textContaining('Spent this month'), findsOneWidget);
  });
}
