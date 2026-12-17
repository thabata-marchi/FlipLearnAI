/// Says whether flashcards may be saved in the cloud right now.
///
/// Cloud saving is a Premium feature: it needs a signed-in account with
/// an active Premium purchase. Kept in core so the data layer can check
/// it without depending on presentation stores.
class CloudAccess {
  String? _userId;
  bool _isPremium = false;

  /// Firebase uid of the signed-in user, or null in demo mode
  String? get userId => _userId;

  /// Whether the signed-in user has Premium
  bool get isPremium => _isPremium;

  /// Uid to sync for, or null when cloud saving is not allowed
  String? get syncUserId => _isPremium ? _userId : null;

  /// Updates the state after sign-in or a purchase changes
  void update({required String? userId, required bool isPremium}) {
    _userId = userId;
    _isPremium = userId != null && isPremium;
  }
}
