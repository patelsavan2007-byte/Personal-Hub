import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Friendly error representation shown in UI; never exposes raw exceptions.
class AppFailure implements Exception {
  const AppFailure({
    required this.message,
    this.code,
    this.isCancelled = false,
    this.requiresRecentLogin = false,
  });

  final String message;
  final String? code;
  final bool isCancelled;
  final bool requiresRecentLogin;

  @override
  String toString() => message;
}

/// Maps Firebase, Google Sign-In, and unexpected errors to [AppFailure].
abstract final class FailureMapper {
  static AppFailure fromException(Object error) {
    if (error is AppFailure) return error;

    if (error is GoogleSignInException) {
      return switch (error.code) {
        GoogleSignInExceptionCode.canceled => const AppFailure(
          message: 'Sign-in cancelled.',
          code: 'cancelled',
          isCancelled: true,
        ),
        GoogleSignInExceptionCode.interrupted ||
        GoogleSignInExceptionCode.uiUnavailable => const AppFailure(
          message: 'Google Sign-In was interrupted. Please try again.',
          code: 'interrupted',
        ),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError => const AppFailure(
          message:
              'Google Sign-In is not configured properly for this build. Check SHA-1 and google-services.json.',
          code: 'google-config',
        ),
        GoogleSignInExceptionCode.userMismatch => const AppFailure(
          message: 'Selected Google account does not match your signed-in account.',
          code: 'user-mismatch',
        ),
        _ => const AppFailure(
          message: 'Could not complete Google Sign-In. Please try again.',
          code: 'google-unknown',
        ),
      };
    }

    if (error is FirebaseAuthException) {
      return switch (error.code) {
        'network-request-failed' => const AppFailure(
          message: 'No internet connection. Please check your network and retry.',
          code: 'network-request-failed',
        ),
        'operation-not-allowed' => const AppFailure(
          message:
              'This sign-in method is disabled in Firebase Console. Enable Anonymous sign-in under Authentication.',
          code: 'operation-not-allowed',
        ),
        'user-disabled' => const AppFailure(
          message: 'This account has been disabled.',
          code: 'user-disabled',
        ),
        'credential-already-in-use' => const AppFailure(
          message: 'This Google account already has saved data.',
          code: 'credential-already-in-use',
        ),
        'account-exists-with-different-credential' => const AppFailure(
          message:
              'An account already exists with this email using another sign-in method.',
          code: 'account-exists-with-different-credential',
        ),
        'requires-recent-login' => const AppFailure(
          message: 'Please sign in again before completing this action.',
          code: 'requires-recent-login',
          requiresRecentLogin: true,
        ),
        'cancelled' || 'web-context-cancelled' => const AppFailure(
          message: 'Sign-in cancelled.',
          code: 'cancelled',
          isCancelled: true,
        ),
        'too-many-requests' => const AppFailure(
          message: 'Too many attempts. Please wait a moment and try again.',
          code: 'too-many-requests',
        ),
        _ => const AppFailure(
          message: 'Authentication failed. Please try again.',
          code: 'auth-error',
        ),
      };
    }

    if (error is FirebaseException) {
      return switch (error.code) {
        'permission-denied' => const AppFailure(
          message: 'You do not have permission to access this data.',
          code: 'permission-denied',
        ),
        'unavailable' => const AppFailure(
          message: 'Server is unreachable right now. Changes are saved offline.',
          code: 'unavailable',
        ),
        'unauthenticated' => const AppFailure(
          message: 'Your session expired. Please sign in again.',
          code: 'unauthenticated',
        ),
        _ => const AppFailure(
          message: 'Could not sync with the cloud. Please try again.',
          code: 'firestore-error',
        ),
      };
    }

    return const AppFailure(
      message: 'Something went wrong. Please try again.',
      code: 'unknown',
    );
  }
}
