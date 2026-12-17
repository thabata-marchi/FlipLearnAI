import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:fliplearnai/features/auth/data/datasources/unavailable_auth_datasource.dart';
import 'package:fliplearnai/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

void main() {
  late MockAuthRemoteDataSource dataSource;
  late AuthRepositoryImpl repository;

  const tUser = AppUser(id: 'uid-1', email: 'ana@example.com');

  setUp(() {
    dataSource = MockAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remoteDataSource: dataSource);
  });

  group('AuthRepositoryImpl', () {
    test('should_ReturnUser_When_GoogleSignInSucceeds', () async {
      // Arrange
      when(() => dataSource.signInWithGoogle()).thenAnswer((_) async => tUser);

      // Act
      final result = await repository.signInWithGoogle();

      // Assert
      expect(result, const Right<Failure, AppUser>(tUser));
    });

    test('should_ReturnAuthFailureWithCode_When_SignInThrows', () async {
      // Arrange
      when(() => dataSource.signInWithGoogle())
          .thenThrow(AuthException('Sign-in canceled.', code: 'canceled'));

      // Act
      final result = await repository.signInWithGoogle();

      // Assert
      final failure = result.fold((f) => f, (_) => null);
      expect(failure, isA<AuthFailure>());
      expect((failure! as AuthFailure).code, 'canceled');
    });

    test('should_ReturnAuthFailure_When_DeleteThrowsUnknown', () async {
      // Arrange
      when(() => dataSource.deleteAccount()).thenThrow(Exception('boom'));

      // Act
      final result = await repository.deleteAccount();

      // Assert
      expect(result.isLeft(), true);
    });

    test('should_ReturnRight_When_SignOutSucceeds', () async {
      // Arrange
      when(() => dataSource.signOut()).thenAnswer((_) async {});

      // Act
      final result = await repository.signOut();

      // Assert
      expect(result.isRight(), true);
    });
  });

  group('UnavailableAuthDataSource', () {
    test('should_FailWithNotConfigured_When_FirebaseIsMissing', () async {
      // Arrange
      final repo = AuthRepositoryImpl(
        remoteDataSource: const UnavailableAuthDataSource(),
      );

      // Act
      final result = await repo.signInWithGoogle();

      // Assert
      final failure = result.fold((f) => f as AuthFailure, (_) => null);
      expect(failure?.code, 'not-configured');
      expect(repo.currentUser, isNull);
    });
  });
}
