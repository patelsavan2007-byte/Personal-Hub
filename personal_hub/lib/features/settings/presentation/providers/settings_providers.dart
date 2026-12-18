import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/data/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => FirestoreSettingsRepository(ref.watch(firestoreProvider)),
);

/// Streams the signed-in user's profile + Firestore sync metadata.
final profileSnapshotProvider = StreamProvider<ProfileSnapshot?>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(settingsRepositoryProvider).watchProfile(uid);
});

/// Exposes just the [UserProfile] AsyncValue for screens.
final userProfileProvider = Provider<AsyncValue<UserProfile?>>((ref) {
  return ref.watch(profileSnapshotProvider).whenData((snap) => snap?.profile);
});

/// True whenever Firestore is serving cached data offline or has pending local writes.
final isOfflineOrPendingProvider = Provider<bool>((ref) {
  return ref.watch(profileSnapshotProvider).asData?.value?.isOfflineOrPending ??
      false;
});

/// Writes updated user preferences or starting balance to `users/{uid}`.
class SettingsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> updateSettings(UserSettings next) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    state = const AsyncLoading();
    try {
      await ref.read(settingsRepositoryProvider).updateSettings(uid, next);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }

  Future<void> updateOpeningBalancePaise(int paise) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    state = const AsyncLoading();
    try {
      await ref
          .read(settingsRepositoryProvider)
          .updateOpeningBalancePaise(uid, paise);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, void>(SettingsController.new);
