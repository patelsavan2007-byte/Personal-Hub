import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/auth/data/user_bootstrap_repository.dart';

void main() {
  group('FirestoreUserBootstrapRepository', () {
    test('seeds V2 user doc, 2 accounts, and 14 expense categories idempotently', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FirestoreUserBootstrapRepository(firestore);

      await repo.ensureUserDocAndSeedDefaults(
        uid: 'uid_1',
        displayName: 'Guest',
        email: '',
      );

      final userDoc = await firestore.collection('users').doc('uid_1').get();
      expect(userDoc.exists, isTrue);
      expect(userDoc.data()?['displayName'], 'Guest');
      expect(userDoc.data()?['openingBalancePaise'], 0);
      expect(userDoc.data()?['schemaVersion'], 2);

      final accounts = await firestore
          .collection('users')
          .doc('uid_1')
          .collection('accounts')
          .get();
      expect(accounts.docs.length, 2);

      final categories = await firestore
          .collection('users')
          .doc('uid_1')
          .collection('categories')
          .get();
      expect(categories.docs.length, 14);

      // Simulate guest upgrading to Google and signing in again.
      await firestore.collection('users').doc('uid_1').update({
        'openingBalancePaise': 250000,
      });

      await repo.updateProfileAfterLink(
        uid: 'uid_1',
        displayName: 'Savan Patel',
        email: 'savan@example.com',
        photoUrl: 'https://example.com/p.png',
      );

      await repo.ensureUserDocAndSeedDefaults(
        uid: 'uid_1',
        displayName: 'Savan Patel',
        email: 'savan@example.com',
        photoUrl: 'https://example.com/p.png',
      );

      final userAfter = await firestore.collection('users').doc('uid_1').get();
      expect(userAfter.data()?['displayName'], 'Savan Patel');
      expect(userAfter.data()?['openingBalancePaise'], 250000);

      final catsAfter = await firestore
          .collection('users')
          .doc('uid_1')
          .collection('categories')
          .get();
      expect(catsAfter.docs.length, 14);

      final accountsAfter = await firestore
          .collection('users')
          .doc('uid_1')
          .collection('accounts')
          .get();
      expect(accountsAfter.docs.length, 2);
    });

    test('deleteAllUserData removes all subcollections and user doc', () async {
      final firestore = FakeFirebaseFirestore();
      final repo = FirestoreUserBootstrapRepository(firestore);

      await repo.ensureUserDocAndSeedDefaults(
        uid: 'uid_2',
        displayName: 'Guest',
        email: '',
      );
      await repo.deleteAllUserData('uid_2');

      expect((await firestore.collection('users').doc('uid_2').get()).exists, isFalse);
      expect(
        (await firestore.collection('users').doc('uid_2').collection('accounts').get()).docs,
        isEmpty,
      );
      expect(
        (await firestore.collection('users').doc('uid_2').collection('categories').get()).docs,
        isEmpty,
      );
    });
  });
}
