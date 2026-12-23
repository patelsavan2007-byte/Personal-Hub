import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/friends/data/friends_repository.dart';
import 'package:personal_hub/features/friends/data/models/friend_models.dart';
import 'package:personal_hub/features/friends/domain/friend_calculator.dart';

final friendsRepositoryProvider = Provider<FriendsRepository>(
  (ref) => FirestoreFriendsRepository(ref.watch(firestoreProvider)),
);

final friendsStreamProvider = StreamProvider<List<Friend>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(friendsRepositoryProvider).watchFriends(uid);
});

final friendEntriesStreamProvider = StreamProvider<List<FriendEntry>>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(const []);
  return ref.watch(friendsRepositoryProvider).watchEntries(uid);
});

final friendEntriesByIdProvider =
    Provider<Map<String, List<FriendEntry>>>((ref) {
  final entries = ref.watch(friendEntriesStreamProvider).asData?.value ?? const [];
  final grouped = <String, List<FriendEntry>>{};
  for (final e in entries) {
    grouped.putIfAbsent(e.friendId, () => []).add(e);
  }
  return grouped;
});

final friendNetBalancesProvider = Provider<Map<String, int>>((ref) {
  final grouped = ref.watch(friendEntriesByIdProvider);
  return {
    for (final item in grouped.entries)
      item.key: FriendCalculator.computeNetBalancePaise(item.value),
  };
});

final friendsTotalsProvider =
    Provider<({int youWillGetPaise, int youWillGivePaise})>((ref) {
  return FriendCalculator.computeTotals(ref.watch(friendNetBalancesProvider));
});

class FriendsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<AppFailure?> addFriend(String name, {String phone = ''}) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref
          .read(friendsRepositoryProvider)
          .addFriend(uid, name, phone: phone);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<AppFailure?> updateFriend(Friend friend) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    try {
      await ref.read(friendsRepositoryProvider).updateFriend(uid, friend);
      return null;
    } catch (e) {
      return FailureMapper.fromException(e);
    }
  }

  Future<AppFailure?> saveEntry(FriendEntry entry) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      final repo = ref.read(friendsRepositoryProvider);
      if (entry.id.isEmpty) {
        await repo.addEntry(uid, entry);
      } else {
        await repo.updateEntry(uid, entry);
      }
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<AppFailure?> addEntry(FriendEntry entry) => saveEntry(entry);

  Future<void> deleteEntry(String friendId, String entryId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref
        .read(friendsRepositoryProvider)
        .deleteEntry(uid, friendId, entryId);
  }

  Future<void> deleteFriend(String friendId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref
        .read(friendsRepositoryProvider)
        .deleteFriendWithEntries(uid, friendId);
  }
}

final friendsControllerProvider = AsyncNotifierProvider<FriendsController, void>(
  FriendsController.new,
);
