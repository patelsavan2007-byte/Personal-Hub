import 'dart:io';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_hub/features/habits/data/loop_habits_importer.dart';

void main() {
  test('LoopHabitsImporter imports all 9 habits and 1336 logs idempotently', () async {
    final rawJson = await File('assets/data/loop_habits_import.json').readAsString();
    final firestore = FakeFirebaseFirestore();
    final importer = LoopHabitsImporter(firestore);

    final first = await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      useLocalFlag: false,
    );
    expect(first.habitsImported, 9);
    expect(first.logsImported, 1336);
    expect(first.skippedAlreadyImported, isFalse);

    final habitsSnap = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('habits')
        .get();
    final logsSnap = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('habitLogs')
        .get();
    expect(habitsSnap.docs.length, 9);
    expect(logsSnap.docs.length, 1336);

    // Second run without force skips silently.
    final second = await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      useLocalFlag: false,
    );
    expect(second.skippedAlreadyImported, isTrue);

    // Forced re-run keeps exact same counts (no duplicates).
    final forced = await importer.importForUser(
      uid: 'HQovO7Ak4kTvyg8cqXPYtExxonR2',
      rawJson: rawJson,
      force: true,
      useLocalFlag: false,
    );
    expect(forced.habitsImported, 9);
    expect(forced.logsImported, 1336);

    final habitsAfter = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('habits')
        .get();
    final logsAfter = await firestore
        .collection('users')
        .doc('HQovO7Ak4kTvyg8cqXPYtExxonR2')
        .collection('habitLogs')
        .get();
    expect(habitsAfter.docs.length, 9);
    expect(logsAfter.docs.length, 1336);
  });
}
