import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/utils/icon_registry.dart';
import 'package:personal_hub/features/migration/domain/schema_v2_defaults.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';

abstract interface class UserBootstrapRepository {
  Future<void> ensureUserDocAndSeedDefaults({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  });

  Future<void> updateProfileAfterLink({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  });

  Future<void> deleteAllUserData(String uid);
}

class FirestoreUserBootstrapRepository implements UserBootstrapRepository {
  FirestoreUserBootstrapRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const List<String> _subcollections = [
    'accounts',
    'categories',
    'habits',
    'habitLogs',
    'transactions',
    'friends',
    'friendEntries',
    'notes',
    'reminders',
  ];

  @override
  Future<void> ensureUserDocAndSeedDefaults({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  }) async {
    final userRef = _firestore.collection('users').doc(uid);
    final existing = await userRef.get();
    final safeName = _clamp(displayName.trim().isEmpty ? 'Guest' : displayName, 120);
    final safeEmail = _clamp(email, 120);

    if (existing.exists) {
      await userRef.set(
        {
          'displayName': safeName,
          'email': safeEmail,
          'photoUrl': photoUrl,
          'lastLoginAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
      return;
    }

    // New user: seed schema v2 profile, 3 default accounts, and 19 categories atomically.
    final batch = _firestore.batch();

    batch.set(userRef, {
      'displayName': safeName,
      'email': safeEmail,
      'photoUrl': photoUrl,
      'openingBalancePaise': 0,
      'monthlyBudgetPaise': null,
      'schemaVersion': AppConstants.currentSchemaVersion,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLoginAt': FieldValue.serverTimestamp(),
      'settings': const UserSettings(
        defaultAccountId: SchemaV2Defaults.cashAccountId,
      ).toMap(),
    });

    for (final acct in SchemaV2Defaults.defaultAccounts) {
      if (acct['id'] == SchemaV2Defaults.bankAccountId) continue;
      final ref = userRef.collection('accounts').doc(acct['id']! as String);
      batch.set(ref, {
        'name': acct['name'],
        'type': acct['type'],
        'iconKey': acct['iconKey'],
        'colorValue': acct['colorValue'],
        'openingBalancePaise': 0,
        'archived': false,
        'sortOrder': acct['sortOrder'],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    for (final cat in SchemaV2Defaults.defaultCategories) {
      if (cat['type'] != 'expense') continue;
      final iconKey = cat['iconKey']! as String;
      final ref = userRef.collection('categories').doc(cat['id']! as String);
      batch.set(ref, {
        'name': cat['name'],
        'type': cat['type'],
        'iconKey': iconKey,
        'iconCode': IconRegistry.fromKey(iconKey).codePoint,
        'colorValue': cat['colorValue'],
        'archived': false,
        'sortOrder': cat['sortOrder'],
        'budgetPaise': null,
      });
    }

    await batch.commit();
  }

  @override
  Future<void> updateProfileAfterLink({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  }) async {
    await _firestore.collection('users').doc(uid).set(
      {
        'displayName': _clamp(displayName.trim().isEmpty ? 'User' : displayName, 120),
        'email': _clamp(email, 120),
        'photoUrl': photoUrl,
        'lastLoginAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteAllUserData(String uid) async {
    final userRef = _firestore.collection('users').doc(uid);

    for (final name in _subcollections) {
      while (true) {
        final snap = await userRef
            .collection(name)
            .limit(AppConstants.firestoreBatchSize)
            .get();
        if (snap.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }

    await userRef.delete();
  }

  String _clamp(String value, int maxLen) {
    final trimmed = value.trim();
    return trimmed.length <= maxLen ? trimmed : trimmed.substring(0, maxLen);
  }
}
