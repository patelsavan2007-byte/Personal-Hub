import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:personal_hub/core/constants/app_constants.dart';
import 'package:personal_hub/core/errors/app_failure.dart';

/// Returned when a guest tries to link a Google account that already has data.
class CredentialAlreadyInUseFailure extends AppFailure {
  const CredentialAlreadyInUseFailure({required this.credential})
      : super(
          message: 'This Google account already has saved data.',
          code: 'credential-already-in-use',
        );

  final AuthCredential credential;
}

abstract interface class AuthRepository {
  Stream<User?> authStateChanges();
  User? get currentUser;

  /// Returns the signed-in [User], or `null` if the user cancelled Google Sign-In.
  Future<User?> signInWithGoogle();

  /// Signs in as a temporary guest using Firebase Anonymous Auth.
  Future<User> signInAnonymously();

  /// Links the current anonymous guest user with a Google account (same UID).
  /// Returns `null` if cancelled; throws [CredentialAlreadyInUseFailure] if taken.
  Future<User?> linkGuestWithGoogle();

  /// Signs in directly with an already-obtained Google [AuthCredential].
  Future<User?> signInWithCredential(AuthCredential credential);

  Future<void> signOut();
  Future<void> deleteCurrentAuthUser();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    required FirebaseAuth firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _auth = firebaseAuth,
        _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize(
      serverClientId: AppConstants.googleServerClientId,
    );
    _googleInitialized = true;
  }

  @override
  Stream<User?> authStateChanges() => _auth.authStateChanges();

  @override
  User? get currentUser => _auth.currentUser;

  Future<OAuthCredential?> _getGoogleCredential() async {
    await _ensureGoogleInitialized();
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AppFailure(
          message:
              'Google Sign-In did not return an ID token. Check Web client ID and SHA-1 in Firebase.',
          code: 'missing-id-token',
        );
      }
      return GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null; // User cancelled silently.
      }
      throw FailureMapper.fromException(e);
    }
  }

  @override
  Future<User?> signInWithGoogle() async {
    final credential = await _getGoogleCredential();
    if (credential == null) return null;
    final userCredential = await _auth.signInWithCredential(credential);
    return userCredential.user;
  }

  @override
  Future<User> signInAnonymously() async {
    final userCredential = await _auth.signInAnonymously();
    final user = userCredential.user;
    if (user == null) {
      throw const AppFailure(
        message: 'Could not start guest mode. Please try again.',
        code: 'anonymous-null-user',
      );
    }
    return user;
  }

  @override
  Future<User?> linkGuestWithGoogle() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AppFailure(
        message: 'No active guest session found.',
        code: 'unauthenticated',
      );
    }
    final credential = await _getGoogleCredential();
    if (credential == null) return null;

    try {
      final linked = await user.linkWithCredential(credential);
      return linked.user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use') {
        throw CredentialAlreadyInUseFailure(
          credential: e.credential ?? credential,
        );
      }
      throw FailureMapper.fromException(e);
    }
  }

  @override
  Future<User?> signInWithCredential(AuthCredential credential) async {
    final result = await _auth.signInWithCredential(credential);
    return result.user;
  }

  @override
  Future<void> signOut() async {
    await _ensureGoogleInitialized();
    await Future.wait([
      _auth.signOut(),
      _googleSignIn.signOut(),
    ]);
  }

  @override
  Future<void> deleteCurrentAuthUser() async {
    final user = _auth.currentUser;
    if (user != null) {
      await user.delete();
    }
    await _ensureGoogleInitialized();
    await _googleSignIn.signOut();
  }
}
