import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/presentation/pages/account_page.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthStore extends Mock implements AuthStore {}

void main() {
  late MockAuthStore store;

  setUp(() {
    store = MockAuthStore();
    when(() => store.isLoading).thenReturn(false);
    when(() => store.errorMessage).thenReturn(null);
    when(() => store.signInWithGoogle()).thenAnswer((_) async => true);
  });

  Widget buildPage() => MaterialApp(home: AccountPage(store: store));

  group('AccountPage', () {
    testWidgets('should_ShowGoogleButton_When_InDemoMode', (tester) async {
      // Arrange
      when(() => store.currentUser).thenReturn(null);

      // Act
      await tester.pumpWidget(buildPage());
      await tester.tap(find.byKey(const Key('google_sign_in_button')));

      // Assert
      verify(() => store.signInWithGoogle()).called(1);
    });

    testWidgets('should_ShowDeleteAccount_When_SignedIn', (tester) async {
      // Arrange
      when(() => store.currentUser).thenReturn(
        const AppUser(id: 'uid-1', displayName: 'Ana', email: 'a@b.com'),
      );

      // Act
      await tester.pumpWidget(buildPage());

      // Assert
      expect(find.text('Ana'), findsOneWidget);
      expect(find.byKey(const Key('delete_account_button')), findsOneWidget);
    });
  });
}
