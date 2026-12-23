import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_hub/features/money/data/models/money_models.dart';

abstract interface class MoneyRepository {
  Stream<List<MoneyAccount>> watchAccounts(String uid);
  Future<String> saveAccount(String uid, MoneyAccount account);
  Future<void> setAccountArchived(String uid, String accountId, bool archived);
  Future<bool> accountHasTransactions(String uid, String accountId);
  Future<void> deleteAccount(String uid, String accountId);

  Stream<List<MoneyCategory>> watchCategories(String uid);
  Future<String> saveCategory(String uid, MoneyCategory category);
  Future<void> setCategoryArchived(String uid, String categoryId, bool archived);
  Future<void> reorderCategories(String uid, List<MoneyCategory> ordered);
  Future<bool> categoryHasTransactions(String uid, String categoryId);
  Future<void> deleteCategory(String uid, String categoryId);

  Stream<List<MoneyTransaction>> watchTransactions(String uid);
  Future<void> saveTransaction(String uid, MoneyTransaction tx);
  Future<void> restoreTransaction(String uid, MoneyTransaction tx);
  Future<void> deleteTransaction(String uid, String txId);
}

class FirestoreMoneyRepository implements MoneyRepository {
  FirestoreMoneyRepository(this._firestore);

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _accounts(String uid) =>
      _firestore.collection('users').doc(uid).collection('accounts');

  CollectionReference<Map<String, dynamic>> _cats(String uid) =>
      _firestore.collection('users').doc(uid).collection('categories');

  CollectionReference<Map<String, dynamic>> _txs(String uid) =>
      _firestore.collection('users').doc(uid).collection('transactions');

  @override
  Stream<List<MoneyAccount>> watchAccounts(String uid) {
    return _accounts(uid).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => MoneyAccount.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return list;
    });
  }

  @override
  Future<String> saveAccount(String uid, MoneyAccount account) async {
    if (account.id.isEmpty) {
      final ref = await _accounts(uid).add({
        ...account.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return ref.id;
    }
    await _accounts(uid)
        .doc(account.id)
        .set(account.toMap(), SetOptions(merge: true));
    return account.id;
  }

  @override
  Future<void> setAccountArchived(
    String uid,
    String accountId,
    bool archived,
  ) async {
    await _accounts(uid).doc(accountId).set(
      {'archived': archived},
      SetOptions(merge: true),
    );
  }

  @override
  Future<bool> accountHasTransactions(String uid, String accountId) async {
    final fromSnap = await _txs(uid)
        .where('accountId', isEqualTo: accountId)
        .limit(1)
        .get();
    if (fromSnap.docs.isNotEmpty) return true;
    final toSnap = await _txs(uid)
        .where('toAccountId', isEqualTo: accountId)
        .limit(1)
        .get();
    return toSnap.docs.isNotEmpty;
  }

  @override
  Future<void> deleteAccount(String uid, String accountId) async {
    await _accounts(uid).doc(accountId).delete();
  }

  @override
  Stream<List<MoneyCategory>> watchCategories(String uid) {
    return _cats(uid).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => MoneyCategory.fromMap(doc.id, doc.data()))
          .toList()
        ..sort((a, b) {
          final byOrder = a.sortOrder.compareTo(b.sortOrder);
          return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
        });
      return list;
    });
  }

  @override
  Future<String> saveCategory(String uid, MoneyCategory category) async {
    if (category.id.isEmpty) {
      final ref = await _cats(uid).add(category.toMap());
      return ref.id;
    }
    await _cats(uid)
        .doc(category.id)
        .set(category.toMap(), SetOptions(merge: true));
    return category.id;
  }

  @override
  Future<void> setCategoryArchived(
    String uid,
    String categoryId,
    bool archived,
  ) async {
    await _cats(uid).doc(categoryId).set(
      {'archived': archived},
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> reorderCategories(
    String uid,
    List<MoneyCategory> ordered,
  ) async {
    final batch = _firestore.batch();
    for (var i = 0; i < ordered.length; i++) {
      batch.set(
        _cats(uid).doc(ordered[i].id),
        {'sortOrder': i},
        SetOptions(merge: true),
      );
    }
    await batch.commit();
  }

  @override
  Future<bool> categoryHasTransactions(String uid, String categoryId) async {
    final snap = await _txs(uid)
        .where('categoryId', isEqualTo: categoryId)
        .limit(1)
        .get();
    return snap.docs.isNotEmpty;
  }

  @override
  Future<void> deleteCategory(String uid, String categoryId) async {
    await _cats(uid).doc(categoryId).delete();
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
