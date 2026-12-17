import 'package:fliplearnai/core/services/cloud_access.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/ai_remote_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/flashcard_local_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/flashcard_remote_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/models/flashcard_model.dart';
import 'package:fliplearnai/features/flashcard/data/repositories/flashcard_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockLocal extends Mock implements FlashcardLocalDataSource {}

class MockCloud extends Mock implements FlashcardRemoteDataSource {}

class MockAI extends Mock implements AIRemoteDataSource {}

void main() {
  late MockLocal local;
  late MockCloud cloud;
  late CloudAccess access;
  late FlashcardRepositoryImpl repository;

  final older = DateTime(2026, 12);
  final newer = DateTime(2026, 12, 10);

  FlashcardModel card(String id, DateTime at, {String front = 'hello'}) =>
      FlashcardModel(
        id: id,
        front: front,
        back: 'olá',
        createdAt: older,
        updatedAt: at,
      );

  setUpAll(() => registerFallbackValue(card('fallback', DateTime(2026))));

  setUp(() {
    local = MockLocal();
    cloud = MockCloud();
    access = CloudAccess()..update(userId: 'uid', isPremium: true);
    repository = FlashcardRepositoryImpl(
      localDataSource: local,
      remoteDataSource: MockAI(),
      cloudDataSource: cloud,
      cloudAccess: access,
    );
    when(() => cloud.saveAll(any(), any())).thenAnswer((_) async {});
    when(() => cloud.save(any(), any())).thenAnswer((_) async {});
    when(() => cloud.delete(any(), any())).thenAnswer((_) async {});
    when(() => local.saveFlashcard(any())).thenAnswer((_) async {});
    when(() => local.updateFlashcard(any())).thenAnswer((_) async {});
    when(() => local.deleteFlashcard(any())).thenAnswer((_) async {});
  });

  group('FlashcardRepositoryImpl.syncWithCloud', () {
    test('should_UploadLocalCards_When_CloudIsEmpty', () async {
      // Arrange
      final local1 = card('1', older);
      when(() => local.getFlashcards()).thenAnswer((_) async => [local1]);
      when(() => cloud.fetchAll('uid')).thenAnswer((_) async => []);

      // Act
      final result = await repository.syncWithCloud();

      // Assert
      expect(result.getOrElse(() => -1), 0);
      verify(() => cloud.saveAll('uid', [local1])).called(1);
    });

    test('should_DownloadCard_When_OnlyInCloud', () async {
      // Arrange
      final remote = card('2', older);
      when(() => local.getFlashcards()).thenAnswer((_) async => []);
      when(() => cloud.fetchAll('uid')).thenAnswer(
        (_) async => [RemoteFlashcard(id: '2', updatedAt: older, card: remote)],
      );

      // Act
      final result = await repository.syncWithCloud();

      // Assert
      expect(result.getOrElse(() => -1), 1);
      verify(() => local.saveFlashcard(remote)).called(1);
    });

    test('should_KeepNewerCloudEdit_When_BothChanged', () async {
      // Arrange
      final remote = card('3', newer, front: 'edited elsewhere');
      when(() => local.getFlashcards())
          .thenAnswer((_) async => [card('3', older)]);
      when(() => cloud.fetchAll('uid')).thenAnswer(
        (_) async => [RemoteFlashcard(id: '3', updatedAt: newer, card: remote)],
      );

      // Act
      await repository.syncWithCloud();

      // Assert
      verify(() => local.updateFlashcard(remote)).called(1);
      verifyNever(() => cloud.saveAll(any(), any()));
    });

    test('should_DeleteLocally_When_DeletedOnOtherDevice', () async {
      // Arrange
      when(() => local.getFlashcards())
          .thenAnswer((_) async => [card('4', older)]);
      when(() => cloud.fetchAll('uid')).thenAnswer(
        (_) async => [RemoteFlashcard(id: '4', updatedAt: newer)],
      );

      // Act
      await repository.syncWithCloud();

      // Assert
      verify(() => local.deleteFlashcard('4')).called(1);
    });

    test('should_Fail_When_UserIsNotPremium', () async {
      // Arrange
      access.update(userId: 'uid', isPremium: false);

      // Act
      final result = await repository.syncWithCloud();

      // Assert
      expect(result.isLeft(), true);
      verifyNever(() => cloud.fetchAll(any()));
    });
  });

  group('FlashcardRepositoryImpl cloud mirror', () {
    test('should_MarkDeletedInCloud_When_PremiumDeletesCard', () async {
      // Act
      await repository.delete('5');
      await Future<void>.delayed(Duration.zero);

      // Assert
      verify(() => cloud.delete('uid', '5')).called(1);
    });

    test('should_NotTouchCloud_When_InDemoMode', () async {
      // Arrange
      access.update(userId: null, isPremium: false);

      // Act
      await repository.create(card('6', older));
      await Future<void>.delayed(Duration.zero);

      // Assert
      verifyNever(() => cloud.save(any(), any()));
    });
  });

  group('FlashcardRepositoryImpl.deleteCloudCopy', () {
    test('should_EraseCloudCards_When_AccountIsDeleted', () async {
      // Arrange
      when(() => cloud.deleteAll('uid')).thenAnswer((_) async {});

      // Act
      final result = await repository.deleteCloudCopy('uid');

      // Assert
      expect(result.isRight(), true);
      verify(() => cloud.deleteAll('uid')).called(1);
    });
  });
}
