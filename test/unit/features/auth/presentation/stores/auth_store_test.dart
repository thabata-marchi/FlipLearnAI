import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliplearnai/features/auth/domain/usecases/delete_account.dart';
import 'package:fliplearnai/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:fliplearnai/features/auth/domain/usecases/sign_out.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class MockSignInWithGoogle extends Mock implements SignInWithGoogle {}

class MockSignOut extends Mock implements SignOut {}

class MockDeleteAccount extends Mock implements DeleteAccount {}

void main() {
  late MockAuthRepository repository;
  late MockSignInWithGoogle signIn;
  late MockSignOut signOut;
  late MockDeleteAccount deleteAccount;
  late StreamController<AppUser?> authChanges;
  late AuthStore store;

  const tUser = AppUser(id: 'uid-1', displayName: 'Ana');

  setUpAll(() => registerFallbackValue(const NoParams()));

  setUp(() {
    repository = MockAuthRepository();
    signIn = MockSignInWithGoogle();
    signOut = MockSignOut();
    deleteAccount = MockDeleteAccount();
    authChanges = StreamController<AppUser?>();
    when(() => repository.currentUser).thenReturn(null);
    when(() => repository.authStateChanges())
        .thenAnswer((_) => authChanges.stream);
    store = AuthStore(
      repository: repository,
      signInWithGoogleUseCase: signIn,
      signOutUseCase: signOut,
      deleteAccountUseCase: deleteAccount,
    )..initialize();
  });

  tearDown(() async {
    await store.dispose();
    await authChanges.close();
  });

  group('AuthStore', () {
    test('should_StartInDemoMode_When_NoUserSignedIn', () {
      expect(store.isDemoMode, true);
    });

    test('should_SetUser_When_GoogleSignInSucceeds', () async {
      // Arrange
      when(() => signIn(any())).thenAnswer((_) async => const Right(tUser));

      // Act
      final ok = await store.signInWithGoogle();

      // Assert
      expect(ok, true);
      expect(store.currentUser, tUser);
      expect(store.isLoading, false);
    });

    test('should_ShowNoError_When_UserCancelsGoogleDialog', () async {
      // Arrange
      when(() => signIn(any())).thenAnswer(
        (_) async => Left(AuthFailure('Sign-in canceled.', code: 'canceled')),
      );

      // Act
      final ok = await store.signInWithGoogle();

      // Assert
      expect(ok, false);
      expect(store.errorMessage, isNull);
    });

    test('should_ShowError_When_SignInFails', () async {
      // Arrange
      when(() => signIn(any()))
          .thenAnswer((_) async => Left(AuthFailure('No internet')));

      // Act
      await store.signInWithGoogle();

      // Assert
      expect(store.errorMessage, 'No internet');
    });

    test('should_ReturnToDemoMode_When_AccountDeleted', () async {
      // Arrange
      authChanges.add(tUser);
      await Future<void>.delayed(Duration.zero);
      when(() => deleteAccount(any()))
          .thenAnswer((_) async => const Right(null));

      // Act
      await store.deleteAccount();

      // Assert
      expect(store.isDemoMode, true);
    });

    test('should_FollowAuthStream_When_UserChangesElsewhere', () async {
      // Act
      authChanges.add(tUser);
      await Future<void>.delayed(Duration.zero);

      // Assert
      expect(store.isSignedIn, true);
    });
  });
}
