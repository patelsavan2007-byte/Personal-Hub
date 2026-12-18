import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';

abstract interface class FriendsRepository {
  Stream<List<Friend>> watchFriends(String uid);
  Stream<List<FriendEntry>> watchEntries(String uid);
  Future<String> addFriend(String uid, String name);
  Future<void> addEntry(String uid, FriendEntry entry);
  Future<void> deleteEntry(String uid, String entryId);
  Future<void> deleteFriendWithEntries(String uid, String friendId);
}

class FirestoreFriendsRepository implements FriendsRepository {
  FirestoreFriendsRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _friendsCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('friends');

  CollectionReference<Map<String, dynamic>> _entriesCol(String uid) =>
      _firestore.collection('users').doc(uid).collection('friendEntries');

  @override
  Stream<List<Friend>> watchFriends(String uid) {
    return _friendsCol(uid)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => Friend.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<List<FriendEntry>> watchEntries(String uid) {
    return _entriesCol(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => FriendEntry.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<String> addFriend(String uid, String name) async {
    final trimmed = name.trim();
    final safeName = trimmed.length <= 120 ? trimmed : trimmed.substring(0, 120);
    final ref = await _friendsCol(uid).add({
      'name': safeName,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  @override
  Future<void> addEntry(String uid, FriendEntry entry) async {
    await _entriesCol(uid).add({
      ...entry.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteEntry(String uid, String entryId) async {
    await _entriesCol(uid).doc(entryId).delete();
  }

  @override
  Future<void> deleteFriendWithEntries(String uid, String friendId) async {
    while (true) {
      final snap = await _entriesCol(uid)
          .where('friendId', isEqualTo: friendId)
          .limit(400)
          .get();
      if (snap.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await _friendsCol(uid).doc(friendId).delete();
  }
}
