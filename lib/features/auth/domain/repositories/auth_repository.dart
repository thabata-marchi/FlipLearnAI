import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';

/// Contract for account operations.
abstract class AuthRepository {
  /// Emits the signed-in user, or null when signed out (demo mode)
  Stream<AppUser?> authStateChanges();

  /// User signed in right now, or null
  AppUser? get currentUser;

  /// Signs in with a Google account
  Future<Either<Failure, AppUser>> signInWithGoogle();

  /// Signs out. Flashcards stay on the device.
  Future<Either<Failure, void>> signOut();

  /// Deletes the account. Required by Google Play for apps with sign-up.
  Future<Either<Failure, void>> deleteAccount();

  /// Refreshes the sign-in token after permissions change
  Future<Either<Failure, void>> refreshSession();
}
