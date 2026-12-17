import 'dart:async';

import 'package:fliplearnai/core/services/cloud_access.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:fliplearnai/features/flashcard/domain/repositories/flashcard_repository.dart';
import 'package:fliplearnai/features/flashcard/domain/usecases/sync_flashcards.dart';
import 'package:fliplearnai/features/flashcard/presentation/stores/flashcard_store.dart';
import 'package:fliplearnai/features/premium/presentation/stores/premium_store.dart';
import 'package:flutter/foundation.dart';
import 'package:mobx/mobx.dart';

/// Connects sign-in, Premium and the flashcard list.
///
/// - Signing in links purchases to the Firebase uid.
/// - Becoming Premium (or opening the app as Premium) uploads the cards
///   on this device and downloads the ones saved on other devices.
class CloudSyncCoordinator {
  /// Constructor
  CloudSyncCoordinator({
    required this.authStore,
    required this.authRepository,
    required this.premiumStore,
    required this.flashcardStore,
    required this.cloudAccess,
    required this.syncFlashcards,
    required this.flashcardRepository,
    this.retryDelays = const [
      Duration.zero,
      Duration(seconds: 5),
      Duration(seconds: 20),
    ],
  });

  /// Account state
  final AuthStore authStore;

  /// Used to refresh the token so Firestore sees Premium
  final AuthRepository authRepository;

  /// Purchase state
  final PremiumStore premiumStore;

  /// Reloaded after a sync changes cards
  final FlashcardStore flashcardStore;

  /// Read by the flashcard repository before each cloud write
  final CloudAccess cloudAccess;

  /// Merges local and cloud cards
  final SyncFlashcards syncFlashcards;

  /// Used to erase the cloud copy before the account is deleted
  final FlashcardRepository flashcardRepository;

  /// Waits between sync attempts. The Premium permission reaches
  /// Firestore a few seconds after the purchase, so the first try right
  /// after buying can be refused.
  final List<Duration> retryDelays;

  final List<ReactionDisposer> _disposers = [];

  /// Starts reacting to sign-in and Premium changes
  void start() {
    _disposers
      ..add(
        reaction<String?>(
          (_) => authStore.currentUser?.id,
          (userId) => unawaited(premiumStore.identify(userId)),
          fireImmediately: true,
        ),
      )
      ..add(
        reaction<String?>(
          (_) => premiumStore.isPremium ? authStore.currentUser?.id : null,
          (syncUserId) {
            cloudAccess.update(
              userId: authStore.currentUser?.id,
              isPremium: premiumStore.isPremium,
            );
            if (syncUserId != null) unawaited(syncNow());
          },
          fireImmediately: true,
        ),
      );
  }

  /// Runs a full sync, retrying while Firestore still refuses access
  Future<bool> syncNow() async {
    for (final delay in retryDelays) {
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (cloudAccess.syncUserId == null) return false;
      await authRepository.refreshSession();
      final result = await syncFlashcards(const NoParams());
      final synced = result.fold((failure) {
        debugPrint('Cloud sync failed: ${failure.message}');
        return false;
      }, (changed) {
        if (changed > 0) unawaited(flashcardStore.loadFlashcards());
        return true;
      });
      if (synced) return true;
    }
    return false;
  }

  /// Deletes the cloud cards, then the account. Cards on this phone stay.
  ///
  /// Returns true when the account was deleted.
  Future<bool> deleteAccountAndCloudData() async {
    final userId = authStore.currentUser?.id;
    if (userId != null) {
      final erased = await flashcardRepository.deleteCloudCopy(userId);
      if (erased.isLeft()) {
        authStore.showError(
          'Could not delete your cloud cards. Check the internet and try '
          'again.',
        );
        return false;
      }
    }
    final deleted = await authStore.deleteAccount();
    if (deleted) cloudAccess.update(userId: null, isPremium: false);
    return deleted;
  }

  /// Stops reacting
  void dispose() {
    for (final dispose in _disposers) {
      dispose();
    }
    _disposers.clear();
  }
}
