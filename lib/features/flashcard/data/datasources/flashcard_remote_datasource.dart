import 'package:fliplearnai/features/flashcard/data/models/flashcard_model.dart';

/// A flashcard as stored in the cloud.
///
/// Deleted cards are kept as tombstones ([isDeleted]) so the deletion
/// reaches the user's other devices instead of the card coming back.
class RemoteFlashcard {
  /// Constructor
  const RemoteFlashcard({
    required this.id,
    required this.updatedAt,
    this.card,
  });

  /// Flashcard id
  final String id;

  /// Last change, used to decide which copy wins
  final DateTime updatedAt;

  /// The card, or null when it was deleted
  final FlashcardModel? card;

  /// Whether this record marks a deleted card
  bool get isDeleted => card == null;
}

/// Cloud storage for a user's flashcards.
abstract class FlashcardRemoteDataSource {
  /// All records of the user, deleted ones included
  Future<List<RemoteFlashcard>> fetchAll(String userId);

  /// Creates or replaces a card
  Future<void> save(String userId, FlashcardModel card);

  /// Creates or replaces many cards at once
  Future<void> saveAll(String userId, List<FlashcardModel> cards);

  /// Marks a card as deleted
  Future<void> delete(String userId, String cardId);

  /// Removes every card of the user (used when the account is deleted)
  Future<void> deleteAll(String userId);
}
