import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';

abstract interface class MoneyRepository {
  Stream<List<MoneyCategory>> watchCategories(String uid);
  Stream<List<MoneyTransaction>> watchTransactions(String uid);
  Future<void> saveTransaction(String uid, MoneyTransaction tx);
  Future<void> restoreTransaction(String uid, MoneyTransaction tx);
  Future<void> deleteTransaction(String uid, String txId);
}

class FirestoreMoneyRepository implements MoneyRepository {
  FirestoreMoneyRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _cats(String uid) =>
      _firestore.collection('users').doc(uid).collection('categories');

  CollectionReference<Map<String, dynamic>> _txs(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  @override
  Stream<List<MoneyCategory>> watchCategories(String uid) {
    return _cats(uid).snapshots().map(
          (snap) => snap.docs
              .map((doc) => MoneyCategory.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Stream<List<MoneyTransaction>> watchTransactions(String uid) {
    return _txs(uid).orderBy('date', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => MoneyTransaction.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> saveTransaction(String uid, MoneyTransaction tx) async {
    if (tx.id.isEmpty) {
      await _txs(uid).add({
        ...tx.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await _txs(uid).doc(tx.id).set(tx.toMap(), SetOptions(merge: true));
    }
  }

  @override
  Future<void> restoreTransaction(String uid, MoneyTransaction tx) async {
    await _txs(uid).doc(tx.id).set({
      ...tx.toMap(),
      'createdAt': tx.createdAt != null
          ? Timestamp.fromDate(tx.createdAt!)
          : FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteTransaction(String uid, String txId) async {
    await _txs(uid).doc(txId).delete();
  }
}
