import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';

/// Buys Premium through the store
class PurchasePremium extends UseCase<bool, NoParams> {
  /// Constructor
  PurchasePremium(this.repository);

  /// Premium repository
  final PremiumRepository repository;

  @override
  Future<Either<Failure, bool>> call(NoParams params) => repository.purchase();
}
