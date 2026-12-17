import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/features/premium/data/datasources/premium_datasource.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';

/// Used when no RevenueCat key was given at build time. Nobody is
/// Premium and the purchase screen says Premium is not available yet.
class UnavailablePremiumDataSource implements PremiumDataSource {
  /// Constructor
  const UnavailablePremiumDataSource();

  static const _message = 'Premium is not available yet.';

  @override
  Future<bool> identify(String? userId) async => false;

  @override
  Stream<bool> premiumChanges() => const Stream<bool>.empty();

  @override
  Future<PremiumOffer> getOffer() async =>
      throw PremiumException(_message, code: 'not-configured');

  @override
  Future<bool> purchase() async =>
      throw PremiumException(_message, code: 'not-configured');

  @override
  Future<bool> restore() async =>
      throw PremiumException(_message, code: 'not-configured');
}
