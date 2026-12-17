import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';

/// Loads the Premium product and price
class GetPremiumOffer extends UseCase<PremiumOffer, NoParams> {
  /// Constructor
  GetPremiumOffer(this.repository);

  /// Premium repository
  final PremiumRepository repository;

  @override
  Future<Either<Failure, PremiumOffer>> call(NoParams params) =>
      repository.getOffer();
}
