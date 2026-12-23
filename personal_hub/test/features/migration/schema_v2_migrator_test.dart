import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/migration/data/schema_v2_migrator.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';

void main() {
  test('SchemaV2Migrator migrates v1 fixture to v2 idempotently', () async {
    final firestore = FakeFirebaseFirestore();
    final userRef = firestore.collection('users').doc('u_v1');

    // Schema v1 fixture (no schemaVersion, no accounts, legacy category string)
    await userRef.set({
      'displayName': 'Savan',
      'email': 'savan@example.com',
      'openingBalancePaise': 150000,
    });
    await userRef.collection('categories').doc('exp_food').set({
      'name': 'Food',
      'type': 'expense',
      'iconCode': 0xe56c,
      'colorValue': 0xFF4F46E5, // legacy indigo
    });
    await userRef.collection('transactions').doc('tx_1').set({
      'type': 'expense',
      'amountPaise': 5000,
      'category': 'Food',
      'note': 'Tea',
      'date': Timestamp.fromDate(DateTime(2026, 12, 1)),
    });
    await userRef.collection('transactions').doc('tx_2').set({
      'type': 'expense',
      'amountPaise': 7000,
      'category': 'Custom Misc',
      'note': 'Unknown cat',
      'date': Timestamp.fromDate(DateTime(2026, 12, 2)),
    });
    await userRef.collection('habits').doc('h_1').set({
      'name': 'Read',
      'days': [1, 2, 3, 4, 5, 6, 7],
      'archived': false,
      'colorValue': 0xFF7C3AED, // legacy purple
    });
    await userRef.collection('habitLogs').doc('h_1_20261201').set({
      'habitId': 'h_1',
      'dateKey': '2026-12-01',
      'done': true,
    });
    final entryDate = DateTime(2026, 12, 10, 12, 0);
    await userRef.collection('friends').doc('f_1').set({'name': 'Rahul'});
    await userRef.collection('friendEntries').doc('fe_1').set({
      'friendId': 'f_1',
      'type': 'gave',
      'amountPaise': 20000,
      'note': '',
      'date': Timestamp.fromDate(entryDate),
    });
    await userRef.collection('notes').doc('n_1').set({
      'title': 'List',
      'body': 'Hello',
      'colorValue': 0,
      'pinned': false,
    });
    await userRef.collection('reminders').doc('r_1').set({
      'title': 'Walk',
      'note': '',
      'dateTime': Timestamp.fromDate(DateTime(2026, 12, 25, 8, 0)),
      'repeat': 'daily',
      'kind': 'alarm',
      'enabled': true,
    });

    final migrator = SchemaV2Migrator(firestore);
    final didRunFirst = await migrator.migrateToV2('u_v1');
    expect(didRunFirst, isTrue);

    // 1. Cash account created with old openingBalancePaise
    final cash = await userRef.collection('accounts').doc(SchemaV2Defaults.cashAccountId).get();
    expect(cash.exists, isTrue);
    expect(cash.data()?['openingBalancePaise'], 150000);

    // 2. Transactions linked to Cash + categoryId (unknown category created)
    final tx1 = await userRef.collection('transactions').doc('tx_1').get();
    expect(tx1.data()?['accountId'], SchemaV2Defaults.cashAccountId);
    expect(tx1.data()?['categoryId'], 'exp_food');
    expect(tx1.data()?['categoryName'], 'Food');

    final tx2 = await userRef.collection('transactions').doc('tx_2').get();
    expect(tx2.data()?['categoryId'], 'exp_custom_misc');
    expect(
      (await userRef.collection('categories').doc('exp_custom_misc').get()).exists,
      isTrue,
    );

    // 3. Habit type and sanitized color
    final h1 = await userRef.collection('habits').doc('h_1').get();
    expect(h1.data()?['type'], 'yesno');
    expect(h1.data()?['colorValue'], isNot(0xFF7C3AED));

    // 3b. HabitLog status backfilled
    final log = await userRef.collection('habitLogs').doc('h_1_20261201').get();
    expect(log.data()?['status'], 'done');

    // 4. Friend lastActivityAt backfilled from newest entry
    final f1 = await userRef.collection('friends').doc('f_1').get();
    expect((f1.data()?['lastActivityAt'] as Timestamp).toDate(), entryDate);

    // 5. Reminder keeps kind=alarm and gets defaults
    final r1 = await userRef.collection('reminders').doc('r_1').get();
    expect(r1.data()?['kind'], 'alarm');
    expect(r1.data()?['snoozeMinutes'], 10);
    expect(r1.data()?['vibrate'], isTrue);

    // 6. Note archived=false & checklist=[]
    final n1 = await userRef.collection('notes').doc('n_1').get();
    expect(n1.data()?['archived'], isFalse);
    expect(n1.data()?['isChecklist'], isFalse);

    // 7. schemaVersion == 2
    final userAfter = await userRef.get();
    expect(userAfter.data()?['schemaVersion'], 2);

    // Run a second time: must return false (idempotent) and create no duplicates.
    final didRunSecond = await migrator.migrateToV2('u_v1');
    expect(didRunSecond, isFalse);
    expect((await userRef.collection('accounts').get()).docs.length, 1);
    expect((await userRef.collection('categories').get()).docs.length, 2);
  });
}
