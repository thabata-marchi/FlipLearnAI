import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fliplearnai/core/errors/exceptions.dart';
import 'package:fliplearnai/features/flashcard/data/datasources/flashcard_remote_datasource.dart';
import 'package:fliplearnai/features/flashcard/data/models/flashcard_model.dart';

/// Stores cards in Firestore at `users/{uid}/flashcards/{cardId}`.
///
/// Firestore keeps writes made offline and sends them when the phone is
/// back online, so callers do not need their own queue.
class FirestoreFlashcardDataSourceImpl implements FlashcardRemoteDataSource {
  /// Constructor
  FirestoreFlashcardDataSourceImpl(this._firestore);

  final FirebaseFirestore _firestore;

  static const _batchLimit = 400;

  CollectionReference<Map<String, dynamic>> _cards(String userId) =>
      _firestore.collection('users').doc(userId).collection('flashcards');

  @override
  Future<List<RemoteFlashcard>> fetchAll(String userId) async {
    try {
      final snapshot = await _cards(userId).get();
      return snapshot.docs.map(_fromDoc).whereType<RemoteFlashcard>().toList();
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Could not load cloud cards');
    }
  }

  @override
  Future<void> save(String userId, FlashcardModel card) async {
    try {
      await _cards(userId).doc(card.id).set(_toData(card));
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Could not save card');
    }
  }

  @override
  Future<void> saveAll(String userId, List<FlashcardModel> cards) async {
    try {
      for (var i = 0; i < cards.length; i += _batchLimit) {
        final batch = _firestore.batch();
        final end = (i + _batchLimit).clamp(0, cards.length);
        for (final card in cards.sublist(i, end)) {
          batch.set(_cards(userId).doc(card.id), _toData(card));
        }
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Could not save cards');
    }
  }

  @override
  Future<void> delete(String userId, String cardId) async {
    try {
      await _cards(userId).doc(cardId).set(<String, dynamic>{
        'id': cardId,
        'deleted': true,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Could not delete card');
    }
  }

  @override
  Future<void> deleteAll(String userId) async {
    try {
      final snapshot = await _cards(userId).get();
      for (var i = 0; i < snapshot.docs.length; i += _batchLimit) {
        final batch = _firestore.batch();
        final end = (i + _batchLimit).clamp(0, snapshot.docs.length);
        for (final doc in snapshot.docs.sublist(i, end)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    } on FirebaseException catch (e) {
      throw ServerException(e.message ?? 'Could not delete cloud cards');
    }
  }

  Map<String, dynamic> _toData(FlashcardModel card) => <String, dynamic>{
        ...card.toJson(),
        'updatedAt': (card.updatedAt ?? card.createdAt).toIso8601String(),
        'deleted': false,
      };

  RemoteFlashcard? _fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final updatedAt = DateTime.tryParse('${data['updatedAt']}');
    if (updatedAt == null) return null;
    if (data['deleted'] == true) {
      return RemoteFlashcard(id: doc.id, updatedAt: updatedAt);
    }
    try {
      return RemoteFlashcard(
        id: doc.id,
        updatedAt: updatedAt,
        card: FlashcardModel.fromJson(data),
      );
    } on Object {
      // Skip records written by another app version that do not parse.
      return null;
    }
  }
}
