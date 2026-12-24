import 'dart:ui';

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
  UserSettings? saved;

  @override
  Stream<ProfileSnapshot> watchProfile(String uid) => Stream.value(
    const ProfileSnapshot(
      profile: UserProfile(uid: 'u1', displayName: 'Guest', email: ''),
      isOfflineOrPending: false,
    ),
  );

  @override
  Future<void> updateSettings(String uid, UserSettings settings) async {
    saved = settings;
  }

  @override
  Future<void> updateOpeningBalancePaise(
    String uid,
    int openingBalancePaise,
  ) async {}

  @override
  Future<void> updateMonthlyBudgetPaise(
    String uid,
    int? monthlyBudgetPaise,
  ) async {}
}

void main() {
  test(
    'Home settings preserve order and recover missing or invalid entries',
    () {
      final settings = UserSettings.fromMap({
        'homeOrder': ['notes', 'unknown', 'notes'],
        'hideHomeDetails': true,
      });
      final saved = UserSettings.fromMap(
        settings.copyWith(currency: 'USD').toMap(),
      );
      expect(saved.homeOrder, [
        HomeSection.notes,
        HomeSection.habits,
        HomeSection.money,
        HomeSection.reminders,
      ]);
      expect(saved.hideHomeDetails, isTrue);
      expect(UserSettings.fromMap({}).homeOrder, HomeSection.values);
    },
  );

  testWidgets(
    'Home shortcuts, primary tabs and secondary tools are accessible',
    (tester) async {
      final repository = _FakeSettingsRepository();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final mockAuth = _MockAuthRepository();
      final mockUser = _MockUser();
      when(() => mockUser.uid).thenReturn('u1');
      when(() => mockUser.displayName).thenReturn('Guest');
      when(() => mockUser.email).thenReturn('');
      when(() => mockUser.photoURL).thenReturn(null);
      when(() => mockUser.isAnonymous).thenReturn(true);
      when(() => mockAuth.authStateChanges())
          .thenAnswer((_) => Stream.value(mockUser));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(mockAuth),
            settingsRepositoryProvider.overrideWithValue(repository),
            schemaMigrationEffectProvider.overrideWith((_) async => false),
            habitsStreamProvider.overrideWith((_) => Stream.value(const [])),
            habitLogsStreamProvider.overrideWith((_) => Stream.value(const [])),
            accountsStreamProvider.overrideWith((_) => Stream.value(const [])),
            categoriesStreamProvider.overrideWith(
              (_) => Stream.value(const []),
            ),
            transactionsStreamProvider.overrideWith(
              (_) => Stream.value(const []),
            ),
            friendsStreamProvider.overrideWith((_) => Stream.value(const [])),
            friendEntriesStreamProvider.overrideWith(
              (_) => Stream.value(const []),
            ),
            notesStreamProvider.overrideWith((_) => Stream.value(const [])),
            remindersStreamProvider.overrideWith((_) => Stream.value(const [])),
            reminderSyncEffectProvider.overrideWithValue(null),
          ],
          child: const PersonalHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      for (final label in ['Habits', 'Money', 'Notes', 'Reminders']) {
        expect(find.text(label), findsNWidgets(2));
      }
      for (final action in [
        'Add habit',
        'Add transaction',
        'Add note',
        'Add reminder',
      ]) {
        expect(find.byTooltip(action), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Add habit'));
      await tester.pumpAndSettle();
      expect(find.text('New habit type'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Customize Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Move Money up'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.byTooltip('Move Money up')).dy,
        lessThan(tester.getTopLeft(find.byTooltip('Move Habits up')).dy),
      );
      await tester.tap(find.text('Hide previews'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save layout'));
      await tester.pumpAndSettle();
      expect(repository.saved?.homeOrder.first, HomeSection.money);
      expect(repository.saved?.hideHomeDetails, isTrue);
      expect(
        find.text(
          'Guest mode. Data is stored only on this phone and can be lost. Sign in with Google to keep it.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Habits').last);
      await tester.pumpAndSettle();
      expect(
        find.text('No habits yet. Add one to start tracking daily.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Money').last);
      await tester.pumpAndSettle();
      expect(find.text('Records'), findsOneWidget);
      expect(find.text('Analysis'), findsOneWidget);
      expect(find.text('Budgets'), findsOneWidget);
      expect(find.text('Accounts'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);

      await tester.tap(find.text('Notes').last);
      await tester.pumpAndSettle();
      expect(find.text('No notes yet'), findsOneWidget);
      await tester.tap(find.text('Reminders').last);
      await tester.pumpAndSettle();
      expect(find.text('No reminders scheduled.'), findsOneWidget);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(find.text('No friends added yet.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Import and export'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('Terms and conditions'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
    },
  );
}
