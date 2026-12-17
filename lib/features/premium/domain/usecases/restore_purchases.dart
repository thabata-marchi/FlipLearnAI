import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';

/// Restores an earlier Premium purchase
class RestorePurchases extends UseCase<bool, NoParams> {
  /// Constructor
  RestorePurchases(this.repository);

  /// Premium repository
  final PremiumRepository repository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) => repository.restore();
}
