import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';

/// Deletes the signed-in account
class DeleteAccount extends UseCase<void, NoParams> {
  /// Constructor
  DeleteAccount(this.repository);

  /// Auth repository
  final AuthRepository repository;

  @override
  Future<Either<Failure, void>> call(NoParams params) =>
      repository.deleteAccount();
}
