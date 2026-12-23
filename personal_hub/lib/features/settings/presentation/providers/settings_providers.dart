import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/features/auth/presentation/providers/auth_providers.dart';
import 'package:personal_hub/features/settings/data/models/user_settings.dart';
import 'package:personal_hub/features/settings/data/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => FirestoreSettingsRepository(ref.watch(firestoreProvider)),
);

final profileSnapshotProvider = StreamProvider<ProfileSnapshot?>((ref) {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return Stream.value(null);
  return ref.watch(settingsRepositoryProvider).watchProfile(uid);
});

final userProfileProvider = Provider<AsyncValue<UserProfile?>>((ref) {
  return ref.watch(profileSnapshotProvider).whenData((snap) => snap?.profile);
});

final isOfflineOrPendingProvider = Provider<bool>((ref) {
  return ref.watch(profileSnapshotProvider).asData?.value?.isOfflineOrPending ??
      false;
});

final userSettingsProvider = Provider<UserSettings>((ref) {
  return ref.watch(userProfileProvider).asData?.value?.settings ??
      const UserSettings();
});

final currencySymbolProvider = Provider<String>((ref) {
  final code = ref.watch(userSettingsProvider).currency;
  return switch (code) {
    'USD' => r'$',
    'EUR' => '€',
    'GBP' => '£',
    _ => '₹',
  };
});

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

  Future<void> updateDefaultAccountId(String accountId) async {
    final current = ref.read(userSettingsProvider);
    if (current.defaultAccountId == accountId) return;
    await updateSettings(current.copyWith(defaultAccountId: accountId));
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

  Future<void> updateMonthlyBudgetPaise(int? paise) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;
    state = const AsyncLoading();
    try {
      await ref
          .read(settingsRepositoryProvider)
          .updateMonthlyBudgetPaise(uid, paise);
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }
}

final settingsControllerProvider =
    AsyncNotifierProvider<SettingsController, void>(SettingsController.new);
