import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';

/// Store billing source for Premium. Throws `PremiumException` on error.
abstract class PremiumDataSource {
  /// Links purchases to [userId] (null = anonymous) and returns status
  Future<bool> identify(String? userId);

  /// Emits whenever the Premium status changes
  Stream<bool> premiumChanges();

  /// Loads the product and its local price
  Future<PremiumOffer> getOffer();

  /// Opens the purchase sheet; returns whether Premium is active
  Future<bool> purchase();

  /// Restores purchases; returns whether Premium is active
  Future<bool> restore();
}
