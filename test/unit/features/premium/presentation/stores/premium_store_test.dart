import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/repositories/premium_repository.dart';
import 'package:fliplearnai/features/premium/domain/usecases/get_premium_offer.dart';
import 'package:fliplearnai/features/premium/domain/usecases/purchase_premium.dart';
import 'package:fliplearnai/features/premium/domain/usecases/restore_purchases.dart';
import 'package:fliplearnai/features/premium/presentation/stores/premium_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPremiumRepository extends Mock implements PremiumRepository {}

class MockGetPremiumOffer extends Mock implements GetPremiumOffer {}

class MockPurchasePremium extends Mock implements PurchasePremium {}

class MockRestorePurchases extends Mock implements RestorePurchases {}

void main() {
  late MockPremiumRepository repository;
  late MockGetPremiumOffer getOffer;
  late MockPurchasePremium purchase;
  late MockRestorePurchases restore;
  late PremiumStore store;

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    repository = MockPremiumRepository();
    getOffer = MockGetPremiumOffer();
    purchase = MockPurchasePremium();
    restore = MockRestorePurchases();
    when(() => repository.premiumChanges())
        .thenAnswer((_) => const Stream<bool>.empty());
    store = PremiumStore(
      repository: repository,
      getOfferUseCase: getOffer,
      purchaseUseCase: purchase,
      restoreUseCase: restore,
    )..initialize();
  });

  group('PremiumStore', () {
    test('should_BecomePremium_When_PurchaseSucceeds', () async {
      // Arrange
      when(() => purchase(any())).thenAnswer((_) async => const Right(true));

      // Act
      final ok = await store.purchase();

      // Assert
      expect(ok, true);
      expect(store.isPremium, true);
    });

    test('should_ShowNoError_When_PurchaseCanceled', () async {
      // Arrange
      when(() => purchase(any())).thenAnswer(
        (_) async => Left(PremiumFailure('Canceled', code: 'canceled')),
      );

      // Act
      await store.purchase();

      // Assert
      expect(store.errorMessage, isNull);
      expect(store.isPremium, false);
    });

    test('should_ShowMessage_When_RestoreFindsNothing', () async {
      // Arrange
      when(() => restore(any())).thenAnswer((_) async => const Right(false));

      // Act
      await store.restore();

      // Assert
      expect(store.errorMessage, 'No Premium purchase was found.');
    });

    test('should_LoadPrice_When_OfferAvailable', () async {
      // Arrange
      const offer = PremiumOffer(priceLabel: r'R$ 19,90', title: 'Premium');
      when(() => getOffer(any())).thenAnswer((_) async => const Right(offer));

      // Act
      await store.loadOffer();

      // Assert
      expect(store.offer, offer);
    });

    test('should_ClearPremium_When_SignedOut', () async {
      // Arrange
      when(() => repository.identify(null))
          .thenAnswer((_) async => const Right(false));
      store.isPremium = true;

      // Act
      await store.identify(null);

      // Assert
      expect(store.isPremium, false);
    });
  });
}
