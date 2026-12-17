import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// [AuthRemoteDataSource] backed by Firebase Authentication and
/// Google Sign-In.
class FirebaseAuthDataSourceImpl implements AuthRemoteDataSource {
  /// Constructor
  FirebaseAuthDataSourceImpl({
    required fb.FirebaseAuth firebaseAuth,
    required GoogleSignIn googleSignIn,
  })  : _firebaseAuth = firebaseAuth,
        _googleSignIn = googleSignIn;

  final fb.FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _initialization;

  /// google_sign_in 7 must be initialized once before any other call.
  Future<void> _ensureInitialized() =>
      _initialization ??= _googleSignIn.initialize();

  @override
  Stream<AppUser?> authStateChanges() =>
      _firebaseAuth.authStateChanges().map(_toAppUser);

  @override
  AppUser? get currentUser => _toAppUser(_firebaseAuth.currentUser);

  @override
  Future<AppUser> signInWithGoogle() async {
    try {
      final credential = await _googleCredential();
      final result = await _firebaseAuth.signInWithCredential(credential);
      final user = _toAppUser(result.user);
      if (user == null) {
        throw AuthException('Sign-in failed. Please try again.');
      }
      return user;
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e), code: e.code);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _ensureInitialized();
      await _googleSignIn.signOut();
      await _firebaseAuth.signOut();
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e), code: e.code);
    }
  }

  @override
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) {
      throw AuthException('No account is signed in.', code: 'no-user');
    }
    try {
      await user.delete();
    } on fb.FirebaseAuthException catch (e) {
      if (e.code != 'requires-recent-login') {
        throw AuthException(_firebaseMessage(e), code: e.code);
      }
      // Firebase only deletes accounts that signed in recently,
      // so confirm with Google once more and retry.
      final credential = await _googleCredential();
      await user.reauthenticateWithCredential(credential);
      await user.delete();
    }
    await _googleSignIn.disconnect();
  }

  @override
  Future<void> refreshSession() async {
    try {
      await _firebaseAuth.currentUser?.getIdToken(true);
    } on fb.FirebaseAuthException catch (e) {
      throw AuthException(_firebaseMessage(e), code: e.code);
    }
  }

  Future<fb.AuthCredential> _googleCredential() async {
    await _ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw AuthException('Google did not return a sign-in token.');
      }
      return fb.GoogleAuthProvider.credential(idToken: idToken);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw AuthException('Sign-in canceled.', code: 'canceled');
      }
      throw AuthException(
        'Could not sign in with Google. Please try again.',
        code: e.code.name,
      );
    }
  }

  AppUser? _toAppUser(fb.User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      email: user.email,
      displayName: user.displayName,
      photoUrl: user.photoURL,
    );
  }

  String _firebaseMessage(fb.FirebaseAuthException e) {
    switch (e.code) {
      case 'network-request-failed':
        return 'No internet connection.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return e.message ?? 'Account error. Please try again.';
    }
  }
}
