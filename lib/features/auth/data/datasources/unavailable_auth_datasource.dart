import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';

/// Used when Firebase could not start (for example, before
/// `flutterfire configure` was run). The app keeps working in demo mode
/// and sign-in reports a clear error instead of crashing.
class UnavailableAuthDataSource implements AuthRemoteDataSource {
  /// Constructor
  const UnavailableAuthDataSource();

  static const _message = 'Accounts are not available right now.';

  @override
  Stream<AppUser?> authStateChanges() => Stream<AppUser?>.value(null);

  @override
  AppUser? get currentUser => null;

  @override
  Future<AppUser> signInWithGoogle() async =>
      throw AuthException(_message, code: 'not-configured');

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deleteAccount() async =>
      throw AuthException(_message, code: 'not-configured');

  @override
  Future<void> refreshSession() async {}
}
