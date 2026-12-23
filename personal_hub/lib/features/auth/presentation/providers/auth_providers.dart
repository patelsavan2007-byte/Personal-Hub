import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:personal_hub/core/errors/app_failure.dart';
import 'package:personal_hub/core/services/reminder_cleanup_service.dart';
import 'package:personal_hub/features/auth/data/auth_repository.dart';
import 'package:personal_hub/features/auth/data/user_bootstrap_repository.dart';
import 'package:personal_hub/features/migration/data/schema_v2_migrator.dart';

sealed class GuestLinkResult {
  const GuestLinkResult();
}

class GuestLinkSucceeded extends GuestLinkResult {
  const GuestLinkSucceeded();
}

class GuestLinkCancelled extends GuestLinkResult {
  const GuestLinkCancelled();
}

class GuestLinkConflict extends GuestLinkResult {
  const GuestLinkConflict(this.credential);
  final AuthCredential credential;
}

class GuestLinkFailed extends GuestLinkResult {
  const GuestLinkFailed(this.failure);
  final AppFailure failure;
}

final firebaseAuthProvider = Provider<FirebaseAuth>(
  (ref) => FirebaseAuth.instance,
);

final firestoreProvider = Provider<FirebaseFirestore>(
  (ref) => FirebaseFirestore.instance,
);

final reminderCleanupServiceProvider = Provider<ReminderCleanupService>(
  (ref) => const NoopReminderCleanupService(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    firebaseAuth: ref.watch(firebaseAuthProvider),
  ),
);

final userBootstrapRepositoryProvider = Provider<UserBootstrapRepository>(
  (ref) => FirestoreUserBootstrapRepository(ref.watch(firestoreProvider)),
);

final schemaV2MigratorProvider = Provider<SchemaV2Migrator>(
  (ref) => SchemaV2Migrator(ref.watch(firestoreProvider)),
);

/// Emits the live Firebase Auth user (null when signed out).
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

/// Convenience provider returning the signed-in user's UID or null.
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).asData?.value?.uid;
});

/// True when the active session is an anonymous guest account.
final isGuestProvider = Provider<bool>((ref) {
  return ref.watch(authStateProvider).asData?.value?.isAnonymous ?? false;
});

/// Runs the idempotent schema v1 to v2 migration once per signed-in user.
final schemaMigrationEffectProvider = FutureProvider<bool>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return false;
  return ref.read(schemaV2MigratorProvider).migrateToV2(uid);
});

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    try {
      final user = await ref.read(authRepositoryProvider).signInWithGoogle();
      if (user == null) {
        state = const AsyncData(null);
        return;
      }
      await ref.read(userBootstrapRepositoryProvider).ensureUserDocAndSeedDefaults(
            uid: user.uid,
            displayName: user.displayName ?? 'User',
            email: user.email ?? '',
            photoUrl: user.photoURL,
          );
      await ref.read(schemaV2MigratorProvider).migrateToV2(user.uid);
      state = const AsyncData(null);
    } catch (error, stack) {
      final failure = FailureMapper.fromException(error);
      if (failure.isCancelled) {
        state = const AsyncData(null);
        return;
      }
      state = AsyncError(failure, stack);
    }
  }

  Future<void> signInAsGuest() async {
    state = const AsyncLoading();
    try {
      final user = await ref.read(authRepositoryProvider).signInAnonymously();
      await ref.read(userBootstrapRepositoryProvider).ensureUserDocAndSeedDefaults(
            uid: user.uid,
            displayName: 'Guest',
            email: '',
            photoUrl: null,
          );
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }

  Future<GuestLinkResult> linkGuestWithGoogle() async {
    state = const AsyncLoading();
    try {
      final user = await ref.read(authRepositoryProvider).linkGuestWithGoogle();
      if (user == null) {
        state = const AsyncData(null);
        return const GuestLinkCancelled();
      }
      await ref.read(userBootstrapRepositoryProvider).updateProfileAfterLink(
            uid: user.uid,
            displayName: user.displayName ?? 'User',
            email: user.email ?? '',
            photoUrl: user.photoURL,
          );
      state = const AsyncData(null);
      return const GuestLinkSucceeded();
    } on CredentialAlreadyInUseFailure catch (conflict) {
      state = const AsyncData(null);
      return GuestLinkConflict(conflict.credential);
    } catch (error) {
      final failure = FailureMapper.fromException(error);
      state = const AsyncData(null);
      if (failure.isCancelled) return const GuestLinkCancelled();
      return GuestLinkFailed(failure);
    }
  }

  Future<void> switchGuestToGoogleCredential(AuthCredential credential) async {
    state = const AsyncLoading();
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final bootstrapRepo = ref.read(userBootstrapRepositoryProvider);
      final guestUser = authRepo.currentUser;

      await ref.read(reminderCleanupServiceProvider).cancelAll();
      if (guestUser != null && guestUser.isAnonymous) {
        await bootstrapRepo.deleteAllUserData(guestUser.uid);
      }

      final googleUser = await authRepo.signInWithCredential(credential);
      if (googleUser != null) {
        await bootstrapRepo.ensureUserDocAndSeedDefaults(
          uid: googleUser.uid,
          displayName: googleUser.displayName ?? 'User',
          email: googleUser.email ?? '',
          photoUrl: googleUser.photoURL,
        );
        await ref.read(schemaV2MigratorProvider).migrateToV2(googleUser.uid);
      }
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }

  Future<void> signOutGoogle() async {
    state = const AsyncLoading();
    try {
      await ref.read(reminderCleanupServiceProvider).cancelAll();
      await ref.read(authRepositoryProvider).signOut();
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }

  Future<void> signOutGuestAndDeleteData() async {
    state = const AsyncLoading();
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = authRepo.currentUser;

      await ref.read(reminderCleanupServiceProvider).cancelAll();
      if (user != null) {
        await ref.read(userBootstrapRepositoryProvider).deleteAllUserData(user.uid);
      }
      try {
        await authRepo.deleteCurrentAuthUser();
      } catch (_) {
        await authRepo.signOut();
      }
      state = const AsyncData(null);
    } catch (error, stack) {
      state = AsyncError(FailureMapper.fromException(error), stack);
    }
  }

  /// Deletes a signed-in Google user's Firestore data and Auth account.
  Future<void> deleteGoogleAccount() async {
    state = const AsyncLoading();
    try {
      final authRepo = ref.read(authRepositoryProvider);
      final user = authRepo.currentUser;
      if (user == null) {
        state = const AsyncData(null);
        return;
      }
      // Re-authenticate via Google credential to avoid requires-recent-login.
      final freshUser = await authRepo.signInWithGoogle();
      if (freshUser == null) {
        state = const AsyncData(null);
        return;
      }
      await ref.read(reminderCleanupServiceProvider).cancelAll();
      await ref.read(userBootstrapRepositoryProvider).deleteAllUserData(freshUser.uid);
      await authRepo.deleteCurrentAuthUser();
      state = const AsyncData(null);
    } catch (error, stack) {
      final failure = FailureMapper.fromException(error);
      if (failure.isCancelled) {
        state = const AsyncData(null);
        return;
      }
      state = AsyncError(failure, stack);
    }
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
