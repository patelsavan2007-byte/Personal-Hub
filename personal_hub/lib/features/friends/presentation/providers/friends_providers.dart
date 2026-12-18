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

/// Groups entries per friend ID and computes net balance for each friend.
final friendNetBalancesProvider = Provider<Map<String, int>>((ref) {
  final entries = ref.watch(friendEntriesStreamProvider).asData?.value ?? const [];
  final grouped = <String, List<FriendEntry>>{};
  for (final e in entries) {
    grouped.putIfAbsent(e.friendId, () => []).add(e);
  }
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

  Future<AppFailure?> addFriend(String name) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref.read(friendsRepositoryProvider).addFriend(uid, name);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<AppFailure?> addEntry(FriendEntry entry) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return const AppFailure(message: 'Please sign in first.');
    state = const AsyncLoading();
    try {
      await ref.read(friendsRepositoryProvider).addEntry(uid, entry);
      state = const AsyncData(null);
      return null;
    } catch (e) {
      final failure = FailureMapper.fromException(e);
      state = AsyncError(failure, StackTrace.current);
      return failure;
    }
  }

  Future<void> deleteEntry(String entryId) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    await ref.read(friendsRepositoryProvider).deleteEntry(uid, entryId);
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
