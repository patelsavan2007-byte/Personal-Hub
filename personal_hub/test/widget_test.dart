import 'dart:ui';

import 'package:material_ui/material_ui.dart' show Checkbox;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart' show SystemChannels;
import 'package:flutter/widgets.dart' show EditableText;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_hub/app.dart';
import 'package:personal_hub/features/auth/data/auth_repository.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/data/friends_repository.dart';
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
        'homeOrder': ['notes', 'unknown', 'todos', 'notes'],
        'hideHomeDetails': true,
      });
      final saved = UserSettings.fromMap(
        settings.copyWith(currency: 'USD').toMap(),
      );
      expect(saved.homeOrder, [
        HomeSection.notes,
        HomeSection.todos,
        HomeSection.habits,
        HomeSection.money,
        HomeSection.friends,
        HomeSection.reminders,
      ]);
      expect(saved.hideHomeDetails, isTrue);
      expect(UserSettings.fromMap({}).homeOrder, HomeSection.values);
    },
  );

  testWidgets(
    'Launcher opens single screens, tracks friend payments and handles Back',
    (tester) async {
      final db = FakeFirebaseFirestore();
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
            firestoreProvider.overrideWithValue(db),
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
            friendsRepositoryProvider.overrideWithValue(
              FirestoreFriendsRepository(FakeFirebaseFirestore()),
            ),
            notesStreamProvider.overrideWith((_) => Stream.value(const [])),
            remindersStreamProvider.overrideWith((_) => Stream.value(const [])),
            reminderSyncEffectProvider.overrideWithValue(null),
          ],
          child: const PersonalHubApp(),
        ),
      );
      await tester.pumpAndSettle();

      double previousY = 0;
      for (final label in [
        'Habits',
        'Money',
        'To-do',
        'Friends',
        'Reminders',
        'Notes',
      ]) {
        final position = tester.getTopLeft(find.text(label));
        expect(position.dy, greaterThan(previousY));
        expect(position.dx, tester.getTopLeft(find.text('Habits')).dx);
        previousY = position.dy;
      }
      expect(find.textContaining('To collect'), findsOneWidget);
      expect(find.textContaining('To pay'), findsOneWidget);
      await tester.tap(find.text('To-do'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add task'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(EditableText).at(1),
        'Finish homework',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save task'));
      await tester.pumpAndSettle();
      expect(find.text('Finish homework'), findsOneWidget);
      await tester.tap(find.byTooltip('Star task'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(find.text('All caught up!'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Starred'));
      await tester.pumpAndSettle();
      expect(find.text('Finish homework'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete task'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('Finish homework'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('1 open'), findsOneWidget);
      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(find.text('No friends added yet.'), findsOneWidget);
      await tester.pageBack();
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

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Customize Home'), findsOneWidget);
      await tester.tap(find.text('Money').last);
      await tester.pumpAndSettle();
      expect(find.text('Records'), findsOneWidget);
      expect(find.text('Analysis'), findsOneWidget);
      expect(find.text('Budgets'), findsNothing);
      expect(find.text('Accounts'), findsNothing);
      expect(find.text('Spent'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);
      expect(find.text('UPI'), findsOneWidget);
      expect(find.text('INCOME'), findsNothing);
      await tester.tap(find.text('Expense'));
      await tester.pumpAndSettle();
      expect(find.text('Income'), findsNothing);
      expect(find.text('Transfer'), findsNothing);
      expect(find.text('Cash'), findsOneWidget);
      await tester.tap(find.text('UPI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(find.text('To collect'), findsOneWidget);
      expect(find.text('To pay'), findsOneWidget);
      await tester.tap(find.text('Analysis'));
      await tester.pumpAndSettle();
      expect(find.text('Income overview'), findsNothing);
      expect(find.text('No expenses for this month.'), findsOneWidget);
      expect(find.text('Categories'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Customize Home'), findsOneWidget);
      await tester.tap(find.text('Notes').last);
      await tester.pumpAndSettle();
      expect(find.text('No notes yet'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Customize Home'), findsOneWidget);
      await tester.tap(find.text('Reminders').last);
      await tester.pumpAndSettle();
      expect(find.text('No reminders scheduled.'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byTooltip('Customize Home'), findsOneWidget);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Friends'));
      await tester.pumpAndSettle();
      expect(find.text('No friends added yet.'), findsOneWidget);
      await tester.tap(find.text('Add friend').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, '999');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Import and export'), findsOneWidget);
      expect(find.text('Privacy policy'), findsOneWidget);
      expect(find.text('Terms and conditions'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      Future<void> tapLabel(String label) async {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await tapLabel('Friends');
      await tapLabel('Add friend');
      await tester.enterText(find.byType(EditableText).at(1), 'Sam');
      await tapLabel('Add');
      await tapLabel('Sam');
      await tester.tap(find.byTooltip('Edit friend'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).first, 'Alex');
      await tapLabel('Save');
      expect(find.text('Alex'), findsOneWidget);
      await tapLabel('To collect');
      await tester.enterText(find.byType(EditableText).first, '120');
      await tester.enterText(find.byType(EditableText).last, 'Lunch');
      await tapLabel('Save');
      expect(find.text('Owes you'), findsOneWidget);
      await tapLabel('Lunch');
      await tester.enterText(find.byType(EditableText).first, '100');
      await tapLabel('Save');
      await tapLabel('Settle up');
      await tapLabel('Record');
      expect(find.text('Settled'), findsOneWidget);
      await tapLabel('To pay');
      await tester.enterText(find.byType(EditableText).first, '50');
      await tapLabel('Save');
      expect(find.text('You owe'), findsOneWidget);
      await tapLabel('Settle up');
      await tapLabel('Record');
      expect(find.text('Settled'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapLabel('Friends');
      await tapLabel('Add friend');
      await tester.enterText(find.byType(EditableText).at(1), 'Jeel');
      await tapLabel('Add');
      await tapLabel('Add friend');
      await tester.enterText(find.byType(EditableText).at(1), 'Poojan');
      await tapLabel('Add');
      await tapLabel('Split bill');
      await tester.enterText(find.byType(EditableText).at(1), '150');
      await tapLabel('Jeel');
      await tapLabel('Poojan');
      expect(find.textContaining('50.00 from each friend'), findsOneWidget);
      await tapLabel('Add shares');
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining('100.00 · To pay'), findsOneWidget);
      var exits = 0;
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemNavigator.pop') exits++;
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Press back again to exit'), findsOneWidget);
      expect(exits, 0);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(exits, 1);
    },
  );
}
