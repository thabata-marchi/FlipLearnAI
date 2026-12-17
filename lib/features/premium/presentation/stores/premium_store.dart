import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';
import 'package:fliplearnai/features/premium/domain/usecases/get_premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/usecases/purchase_premium.dart';
import 'package:fliplearnai/features/premium/domain/usecases/restore_purchases.dart';
import 'package:mobx/mobx.dart';

part 'premium_store.g.dart';

/// MobX store for Premium (cloud backup) purchases.
class PremiumStore = _PremiumStoreBase with _$PremiumStore;

abstract class _PremiumStoreBase with Store {
  /// Constructor
  _PremiumStoreBase({
    required PremiumRepository repository,
    required GetPremiumOffer getOfferUseCase,
    required PurchasePremium purchaseUseCase,
    required RestorePurchases restoreUseCase,
  })  : _repository = repository,
        _getOffer = getOfferUseCase,
        _purchase = purchaseUseCase,
        _restore = restoreUseCase;

  final PremiumRepository _repository;
  final GetPremiumOffer _getOffer;
  final PurchasePremium _purchase;
  final RestorePurchases _restore;
  StreamSubscription<bool>? _subscription;

  /// Whether the signed-in user owns Premium
  @observable
  bool isPremium = false;

  /// Product and price from the store, once loaded
  @observable
  PremiumOffer? offer;

  /// Whether a store action is running
  @observable
  bool isLoading = false;

  /// Last error to show, if any
  @observable
  String? errorMessage;

  /// Starts listening to purchase updates. Call once at startup.
  void initialize() {
    _subscription ??= _repository.premiumChanges().listen(_onPremiumChanged);
  }

  @action
  void _onPremiumChanged(bool value) {
    isPremium = value;
  }

  /// Links purchases to the signed-in user, or clears them on sign-out
  @action
  Future<void> identify(String? userId) async {
    final result = await _repository.identify(userId);
    isPremium = result.getOrElse(() => false);
  }

  /// Loads the product price for the purchase screen
  @action
  Future<void> loadOffer() async {
    if (offer != null) return;
    final result = await _getOffer(const NoParams());
    result.fold(_handleFailure, (value) => offer = value);
  }

  /// Opens the store purchase sheet. Returns true when Premium is active.
  @action
  Future<bool> purchase() => _runPurchase(() => _purchase(const NoParams()));

  /// Restores an earlier purchase. Returns true when Premium is active.
  @action
  Future<bool> restore() => _runPurchase(() => _restore(const NoParams()));

  /// Stops listening to purchase updates
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<bool> _runPurchase(
    Future<Either<Failure, bool>> Function() action,
  ) async {
    isLoading = true;
    errorMessage = null;
    try {
      final result = await action();
      return result.fold<bool>((failure) {
        _handleFailure(failure);
        return false;
      }, (active) {
        isPremium = active;
        if (!active) errorMessage = 'No Premium purchase was found.';
        return active;
      });
    } finally {
      isLoading = false;
    }
  }

  void _handleFailure(Failure failure) {
    // Closing the store sheet is the user's choice, not an error.
    final canceled = failure is PremiumFailure && failure.code == 'canceled';
    errorMessage = canceled ? null : failure.message;
  }
}
