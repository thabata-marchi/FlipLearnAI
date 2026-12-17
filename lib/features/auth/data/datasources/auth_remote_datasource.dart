import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';

/// Remote source for account operations.
///
/// Throws an `AuthException` (core/errors) on failure.
abstract class AuthRemoteDataSource {
  /// Emits the signed-in user, or null when signed out
  Stream<AppUser?> authStateChanges();

  /// User signed in right now, or null
  AppUser? get currentUser;

  /// Signs in with a Google account
  Future<AppUser> signInWithGoogle();

  /// Signs out of Firebase and Google
  Future<void> signOut();

  /// Deletes the Firebase account, asking Google again if needed
  Future<void> deleteAccount();

  /// Fetches a fresh sign-in token so new permissions (such as Premium)
  /// reach the Firestore security rules
  Future<void> refreshSession();
}
