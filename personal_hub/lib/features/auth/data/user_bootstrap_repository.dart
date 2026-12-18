import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';

abstract interface class UserBootstrapRepository {
  /// Creates `users/{uid}` and seeds default categories on first login,
  /// or merges profile info on returning logins (idempotent, never duplicates).
  Future<void> ensureUserDocAndSeedDefaults({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  });

  /// Updates name/email/photo after a guest upgrades to Google, keeping all data.
  Future<void> updateProfileAfterLink({
    required String uid,
    required String displayName,
    required String email,
    String? photoUrl,
  });

  /// Deletes all subcollections under `users/{uid}` in batches of 400, then `users/{uid}`.
  Future<void> deleteAllUserData(String uid);
}

class FirestoreUserBootstrapRepository implements UserBootstrapRepository {
  FirestoreUserBootstrapRepository(this._firestore);

  final FirebaseFirestore _firestore;

  static const List<String> _subcollections = [
    'categories',
    'habits',
    'habitLogs',
    'transactions',
    'friends',
    'friendEntries',
    'notes',
    'reminders',
    'wallets', // Clean up legacy docs if any existed from earlier setup.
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
      // Returning user: refresh profile metadata without touching openingBalancePaise or settings.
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

    // First login: create user doc + 11 default categories in ONE atomic batch.
    // Deterministic category IDs guarantee zero duplicates even across offline races.
    final batch = _firestore.batch();

    batch.set(userRef, {
      'displayName': safeName,
      'email': safeEmail,
      'photoUrl': photoUrl,
      'openingBalancePaise': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'lastLoginAt': FieldValue.serverTimestamp(),
      'settings': const UserSettings().toMap(),
    });

    for (final cat in defaultCategories) {
      final catRef = userRef.collection('categories').doc(cat.id);
      batch.set(catRef, {
        'name': cat.name,
        'iconCode': cat.iconCode,
        'colorValue': cat.colorValue,
        'type': cat.type,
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
        final snap = await userRef.collection(name).limit(400).get();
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

class SeedCategory {
  const SeedCategory(this.id, this.name, this.type, this.iconCode, this.colorValue);
  final String id;
  final String name;
  final String type;
  final int iconCode;
  final int colorValue;
}

final List<SeedCategory> defaultCategories = [
  // Expense (7)
  SeedCategory('exp_food', 'Food', 'expense', Icons.restaurant_rounded.codePoint, 0xFFEA580C),
  SeedCategory('exp_travel', 'Travel', 'expense', Icons.directions_bus_rounded.codePoint, 0xFF0284C7),
  SeedCategory('exp_shopping', 'Shopping', 'expense', Icons.shopping_bag_rounded.codePoint, 0xFF7C3AED),
  SeedCategory('exp_bills', 'Bills', 'expense', Icons.receipt_long_rounded.codePoint, 0xFFE11D48),
  SeedCategory('exp_recharge', 'Recharge', 'expense', Icons.phone_android_rounded.codePoint, 0xFF0D9488),
  SeedCategory('exp_fun', 'Fun', 'expense', Icons.celebration_rounded.codePoint, 0xFFD97706),
  SeedCategory('exp_other', 'Other', 'expense', Icons.category_rounded.codePoint, 0xFF6B7280),
  // Income (4)
  SeedCategory('inc_pocket_money', 'Pocket money', 'income', Icons.account_balance_wallet_rounded.codePoint, 0xFF16A34A),
  SeedCategory('inc_salary', 'Salary', 'income', Icons.work_rounded.codePoint, 0xFF4F46E5),
  SeedCategory('inc_gift', 'Gift', 'income', Icons.card_giftcard_rounded.codePoint, 0xFFD97706),
  SeedCategory('inc_other', 'Other', 'income', Icons.add_circle_rounded.codePoint, 0xFF0D9488),
];
