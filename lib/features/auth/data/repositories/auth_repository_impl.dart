import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';

/// Implementation of [AuthRepository]
class AuthRepositoryImpl implements AuthRepository {
  /// Constructor
  AuthRepositoryImpl({required this.remoteDataSource});

  /// Firebase (or unavailable) data source
  final AuthRemoteDataSource remoteDataSource;

  @override
  Stream<AppUser?> authStateChanges() => remoteDataSource.authStateChanges();

  @override
  AppUser? get currentUser => remoteDataSource.currentUser;

  @override
  Future<Either<Failure, AppUser>> signInWithGoogle() =>
      _guard(remoteDataSource.signInWithGoogle);

  @override
  Future<Either<Failure, void>> signOut() => _guard(remoteDataSource.signOut);

  @override
  Future<Either<Failure, void>> deleteAccount() =>
      _guard(remoteDataSource.deleteAccount);

  @override
  Future<Either<Failure, void>> refreshSession() =>
      _guard(remoteDataSource.refreshSession);

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Right(await action());
    } on AuthException catch (e) {
      return Left(AuthFailure(e.message, code: e.code));
    } on Exception {
      return Left(AuthFailure('Account error. Please try again.'));
    }
  }
}
