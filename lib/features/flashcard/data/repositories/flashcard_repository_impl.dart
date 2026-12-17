import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/services/cloud_access.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/ai_remote_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/flashcard_local_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/flashcard_remote_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/models/flashcard_model.dart';
import 'package:fliplearnai/features/flashcard/domain/entities/flashcard.dart';
import 'package:fliplearnai/features/flashcard/domain/repositories/flashcard_repository.dart';
import 'package:flutter/foundation.dart';

/// Implementation of FlashcardRepository
///
/// Coordinates between local and remote data sources and
/// converts exceptions to Failures for domain layer.
class FlashcardRepositoryImpl extends FlashcardRepository {
  /// Constructor
  FlashcardRepositoryImpl({
    required this.localDataSource,
    required this.remoteDataSource,
    this.cloudDataSource,
    this.cloudAccess,
  });

  /// Local data source for Hive operations
  final FlashcardLocalDataSource localDataSource;

  /// Remote data source for AI operations
  final AIRemoteDataSource remoteDataSource;

  /// Cloud copy of the cards (Firestore). Null when Firebase is off.
  final FlashcardRemoteDataSource? cloudDataSource;

  /// Whether the current user may save to the cloud (Premium)
  final CloudAccess? cloudAccess;

  String? get _cloudUserId =>
      cloudDataSource == null ? null : cloudAccess?.syncUserId;

  /// Mirrors a local change to the cloud without blocking the UI.
  ///
  /// The device copy is the source of truth, so a cloud error is only
  /// logged; the next sync sends the card again.
  void _mirror(Future<void> Function(FlashcardRemoteDataSource, String) op) {
    final userId = _cloudUserId;
    final cloud = cloudDataSource;
    if (userId == null || cloud == null) return;
    unawaited(
      op(cloud, userId).catchError((Object error) {
        debugPrint('Cloud save failed, will retry on next sync: $error');
      }),
    );
  }

  @override
  Future<Either<Failure, List<Flashcard>>> getAll() async {
    try {
      final models = await localDataSource.getFlashcards();
      final entities = models.map((m) => m.toEntity()).toList();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to load flashcards'));
    }
  }

  @override
  Future<Either<Failure, Flashcard>> getById(String id) async {
    try {
      final model = await localDataSource.getFlashcardById(id);
      if (model == null) {
        return Left(CacheFailure('Flashcard not found'));
      }
      return Right(model.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to load flashcard'));
    }
  }

  @override
  Future<Either<Failure, Flashcard>> create(Flashcard flashcard) async {
    try {
      final model = FlashcardModel.fromEntity(flashcard);
      await localDataSource.saveFlashcard(model);
      _mirror((cloud, userId) => cloud.save(userId, model));
      return Right(model.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to create flashcard'));
    }
  }

  @override
  Future<Either<Failure, Flashcard>> update(Flashcard flashcard) async {
    try {
      final model = FlashcardModel.fromEntity(flashcard);
      await localDataSource.updateFlashcard(model);
      _mirror((cloud, userId) => cloud.save(userId, model));
      return Right(model.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to update flashcard'));
    }
  }

  @override
  Future<Either<Failure, void>> delete(String id) async {
    try {
      await localDataSource.deleteFlashcard(id);
      _mirror((cloud, userId) => cloud.delete(userId, id));
      return const Right(null);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to delete flashcard'));
    }
  }

  @override
  Future<Either<Failure, Flashcard>> generateWithAI({
    required String word,
    required String aiProvider,
    required String apiKey,
  }) async {
    try {
      final model = await remoteDataSource.generateFlashcard(
        word: word,
        aiProvider: aiProvider,
        apiKey: apiKey,
      );

      // Convert to entity
      final entity = model.toEntity();

      // Save to local storage for future access
      // Convert entity to model to save
      await localDataSource.saveFlashcard(model);
      _mirror((cloud, userId) => cloud.save(userId, model));

      return Right(entity);
    } on AIServiceException catch (e) {
      return Left(AIServiceFailure(e.message, code: e.code));
    } on NetworkException catch (e) {
      return Left(NetworkFailure(e.message));
    } catch (e) {
      return Left(UnknownFailure('Failed to generate flashcard with AI'));
    }
  }

  @override
  Future<Either<Failure, Flashcard>> toggleFavorite(String id) async {
    try {
      final model = await localDataSource.getFlashcardById(id);
      if (model == null) {
        return Left(CacheFailure('Flashcard not found'));
      }

      final updatedModel = model.copyWith(
        isFavorite: !model.isFavorite,
        updatedAt: DateTime.now(),
      );
      await localDataSource.updateFlashcard(updatedModel);
      _mirror((cloud, userId) => cloud.save(userId, updatedModel));

      return Right(updatedModel.toEntity());
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to update favorite status'));
    }
  }

  @override
  Future<Either<Failure, List<Flashcard>>> search(String query) async {
    try {
      final allModels = await localDataSource.getFlashcards();

      final lowerQuery = query.toLowerCase();
      final filtered = allModels
          .where(
            (model) =>
                model.front.toLowerCase().contains(lowerQuery) ||
                model.back.toLowerCase().contains(lowerQuery),
          )
          .toList();

      final entities = filtered.map((m) => m.toEntity()).toList();
      return Right(entities);
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } catch (e) {
      return Left(CacheFailure('Failed to search flashcards'));
    }
  }

  @override
  Future<Either<Failure, int>> syncWithCloud() async {
    final userId = _cloudUserId;
    final cloud = cloudDataSource;
    if (userId == null || cloud == null) {
      return Left(ValidationFailure('Cloud backup needs Premium'));
    }
    try {
      final localCards = {
        for (final card in await localDataSource.getFlashcards()) card.id: card,
      };
      final remoteCards = {
        for (final record in await cloud.fetchAll(userId)) record.id: record,
      };
      final toUpload = <FlashcardModel>[];
      var changedHere = 0;

      for (final local in localCards.values) {
        final remote = remoteCards[local.id];
        if (remote == null || _changedAt(local).isAfter(remote.updatedAt)) {
          toUpload.add(local);
        } else if (remote.updatedAt.isAfter(_changedAt(local))) {
          if (remote.isDeleted) {
            await localDataSource.deleteFlashcard(local.id);
          } else {
            await localDataSource.updateFlashcard(remote.card!);
          }
          changedHere++;
        }
      }
      for (final remote in remoteCards.values) {
        if (!localCards.containsKey(remote.id) && !remote.isDeleted) {
          await localDataSource.saveFlashcard(remote.card!);
          changedHere++;
        }
      }
      if (toUpload.isNotEmpty) await cloud.saveAll(userId, toUpload);
      return Right(changedHere);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } on CacheException catch (e) {
      return Left(CacheFailure(e.message));
    } on Exception {
      return Left(UnknownFailure('Failed to sync with the cloud'));
    }
  }

  @override
  Future<Either<Failure, void>> deleteCloudCopy(String userId) async {
    final cloud = cloudDataSource;
    if (cloud == null) return const Right(null);
    try {
      await cloud.deleteAll(userId);
      return const Right(null);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }

  DateTime _changedAt(FlashcardModel card) => card.updatedAt ?? card.createdAt;
}
