import 'dart:async';

import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/features/premium/data/datasources/premium_datasource.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// [PremiumDataSource] using RevenueCat over Google Play / App Store
/// billing.
///
/// The RevenueCat App User ID is the Firebase uid, so the RevenueCat
/// Firebase integration can set the `revenueCatEntitlements` claim that
/// Firestore rules check.
class RevenueCatDataSourceImpl implements PremiumDataSource {
  /// Constructor
  RevenueCatDataSourceImpl({required this.apiKey});

  /// Public SDK key of the platform (Android or iOS)
  final String apiKey;

  /// Entitlement id created in the RevenueCat dashboard
  static const entitlementId = 'premium';

  final StreamController<bool> _changes = StreamController<bool>.broadcast();
  Future<void>? _configuration;

  Future<void> _ensureConfigured() => _configuration ??= _configure();

  Future<void> _configure() async {
    await Purchases.configure(PurchasesConfiguration(apiKey));
    Purchases.addCustomerInfoUpdateListener(
      (info) => _changes.add(_isPremium(info)),
    );
  }

  @override
  Future<bool> identify(String? userId) => _guard(() async {
        await _ensureConfigured();
        final CustomerInfo info;
        if (userId == null) {
          info = await Purchases.isAnonymous
              ? await Purchases.getCustomerInfo()
              : await Purchases.logOut();
        } else {
          info = (await Purchases.logIn(userId)).customerInfo;
        }
        return _isPremium(info);
      });

  @override
  Stream<bool> premiumChanges() => _changes.stream;

  @override
  Future<PremiumOffer> getOffer() => _guard(() async {
        final package = await _premiumPackage();
        return PremiumOffer(
          priceLabel: package.storeProduct.priceString,
          title: package.storeProduct.title,
        );
      });

  @override
  Future<bool> purchase() => _guard(() async {
        final package = await _premiumPackage();
        final result = await Purchases.purchase(
          PurchaseParams.package(package),
        );
        return _isPremium(result.customerInfo);
      });

  @override
  Future<bool> restore() => _guard(() async {
        await _ensureConfigured();
        return _isPremium(await Purchases.restorePurchases());
      });

  /// Lifetime package of the current offering, or its first package.
  Future<Package> _premiumPackage() async {
    await _ensureConfigured();
    final offering = (await Purchases.getOfferings()).current;
    final package = offering?.lifetime ??
        (offering?.availablePackages.isNotEmpty ?? false
            ? offering!.availablePackages.first
            : null);
    if (package == null) {
      throw PremiumException(
        'Premium is not available in the store yet.',
        code: 'no-product',
      );
    }
    return package;
  }

  bool _isPremium(CustomerInfo info) =>
      info.entitlements.active.containsKey(entitlementId);

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        throw PremiumException('Purchase canceled.', code: 'canceled');
      }
      if (code == PurchasesErrorCode.networkError) {
        throw PremiumException('No internet connection.', code: 'network');
      }
      throw PremiumException(
        'The store could not complete this. Please try again.',
        code: code.name,
      );
    }
  }
}
