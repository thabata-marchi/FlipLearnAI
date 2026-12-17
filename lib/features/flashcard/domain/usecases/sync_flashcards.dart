import 'package:dartz/dartz.dart';
import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/flashcard/domain/repositories/flashcard_repository.dart';

/// Merges local cards with the cloud copy (Premium only).
///
/// Returns the number of cards changed on this device.
class SyncFlashcards extends UseCase<int, NoParams> {
  /// Constructor
  SyncFlashcards(this.repository);

  /// Flashcard repository
  final FlashcardRepository repository;

  @override
  Future<Either<Failure, int>> call(NoParams params) =>
      repository.syncWithCloud();
}
