import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';

/// Contract for buying and checking Premium.
///
/// Purchases go through Google Play / App Store billing, as both stores
/// require for digital features.
abstract class PremiumRepository {
  /// Links purchases to the signed-in user (null signs out) and returns
  /// whether that user has Premium
  Future<Either<Failure, bool>> identify(String? userId);

  /// Emits whenever the Premium status changes
  Stream<bool> premiumChanges();

  /// Loads the product and its local price
  Future<Either<Failure, PremiumOffer>> getOffer();

  /// Opens the store purchase sheet. Returns true when Premium is active.
  Future<Either<Failure, bool>> purchase();

  /// Restores an earlier purchase. Returns true when Premium is active.
  Future<Either<Failure, bool>> restore();
}
