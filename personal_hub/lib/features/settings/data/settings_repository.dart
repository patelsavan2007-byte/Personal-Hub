import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';

/// Pairs profile document with Firestore sync metadata for OfflineChip.
class ProfileSnapshot {
  const ProfileSnapshot({
    required this.profile,
    required this.isOfflineOrPending,
  });

  final UserProfile? profile;
  final bool isOfflineOrPending;
}

abstract interface class SettingsRepository {
  Stream<ProfileSnapshot> watchProfile(String uid);
  Future<void> updateSettings(String uid, UserSettings settings);
  Future<void> updateOpeningBalancePaise(String uid, int openingBalancePaise);
  Future<void> updateMonthlyBudgetPaise(String uid, int? monthlyBudgetPaise);
}

class FirestoreSettingsRepository implements SettingsRepository {
  FirestoreSettingsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Stream<ProfileSnapshot> watchProfile(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final profile = snap.exists ? UserProfile.fromMap(uid, snap.data()) : null;
      final isOfflineOrPending =
          snap.metadata.hasPendingWrites || snap.metadata.isFromCache;
      return ProfileSnapshot(
        profile: profile,
        isOfflineOrPending: isOfflineOrPending,
      );
    });
  }

  @override
  Future<void> updateSettings(String uid, UserSettings settings) async {
    await _firestore.collection('users').doc(uid).set(
      {'settings': settings.toMap()},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> updateOpeningBalancePaise(
    String uid,
    int openingBalancePaise,
  ) async {
    await _firestore.collection('users').doc(uid).set(
      {'openingBalancePaise': openingBalancePaise},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> updateMonthlyBudgetPaise(
    String uid,
    int? monthlyBudgetPaise,
  ) async {
    await _firestore.collection('users').doc(uid).set(
      {'monthlyBudgetPaise': monthlyBudgetPaise},
      SetOptions(merge: true),
    );
  }
}
