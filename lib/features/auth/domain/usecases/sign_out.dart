import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';

/// Signs out of the account
class SignOut extends UseCase<void, NoParams> {
  /// Constructor
  SignOut(this.repository);

  /// Auth repository
  final AuthRepository repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) => repository.signOut();
}
