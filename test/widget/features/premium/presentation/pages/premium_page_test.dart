import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:fliplearnai/features/premium/domain/entities/premium_offer.dart';
import 'package:fliplearnai/features/premium/presentation/pages/premium_page.dart';
import 'package:fliplearnai/features/premium/presentation/stores/premium_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPremiumStore extends Mock implements PremiumStore {}

class MockAuthStore extends Mock implements AuthStore {}

void main() {
  late MockPremiumStore premium;
  late MockAuthStore auth;

  setUp(() {
    premium = MockPremiumStore();
    auth = MockAuthStore();
    when(() => premium.loadOffer()).thenAnswer((_) async {});
    when(() => premium.purchase()).thenAnswer((_) async => false);
    when(() => premium.isLoading).thenReturn(false);
    when(() => premium.isPremium).thenReturn(false);
    when(() => premium.errorMessage).thenReturn(null);
    when(() => premium.offer).thenReturn(
      const PremiumOffer(priceLabel: r'R$ 19,90', title: 'Premium'),
    );
  });

  Widget buildPage() => MaterialApp(
        home: PremiumPage(premiumStore: premium, authStore: auth),
      );

  group('PremiumPage', () {
    testWidgets('should_ShowPriceAndBuy_When_SignedIn', (tester) async {
      // Arrange
      when(() => auth.isSignedIn).thenReturn(true);

      // Act
      await tester.pumpWidget(buildPage());
      await tester.tap(find.byKey(const Key('buy_premium_button')));

      // Assert
      expect(find.text(r'Unlock for R$ 19,90'), findsOneWidget);
      verify(() => premium.purchase()).called(1);
    });

    testWidgets('should_AskToSignIn_When_InDemoMode', (tester) async {
      // Arrange
      when(() => auth.isSignedIn).thenReturn(false);

      // Act
      await tester.pumpWidget(buildPage());

      // Assert
      expect(find.byKey(const Key('premium_sign_in_button')), findsOneWidget);
      expect(find.byKey(const Key('buy_premium_button')), findsNothing);
    });
  });
}
