import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';

/// Signs in with a Google account
class SignInWithGoogle extends UseCase<AppUser, NoParams> {
  /// Constructor
  SignInWithGoogle(this.repository);

  /// Auth repository
  final AuthRepository repository;

  @override
  Future<Either<Failure, AppUser>> call(NoParams params) =>
      repository.signInWithGoogle();
}
