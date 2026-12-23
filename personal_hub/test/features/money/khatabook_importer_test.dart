import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/money/data/khatabook_importer.dart';

void main() {
  test('KhatabookImporter imports 8 categories and 24 unique expenses (213800 paise) without overlap', () async {
    final rawJson = await File('assets/data/khatabook_import.json').readAsString();
    final firestore = FakeFirebaseFirestore();
    final importer = KhatabookImporter(firestore);

    final first = await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      useLocalFlag: false,
    );
    expect(first.categoriesImported, 8);
    expect(first.transactionsImported, 24);
    expect(first.totalExpensePaise, 213800);
    expect(first.skippedAlreadyImported, isFalse);

    final txSnap = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('transactions')
        .get();
    expect(txSnap.docs.length, 24);

    // Second run without force skips silently.
    final second = await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      useLocalFlag: false,
    );
    expect(second.skippedAlreadyImported, isTrue);

    // Forced re-run keeps exact same 24 docs (zero duplicates).
    await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      force: true,
      useLocalFlag: false,
    );
    final txAfter = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('transactions')
        .get();
    expect(txAfter.docs.length, 24);
  });
}
