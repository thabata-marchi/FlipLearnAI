import 'package:equatable/equatable.dart';

/// Signed-in user of the app.
///
/// Only exists for people who created an account. Demo users have no
/// [AppUser] and keep their flashcards on the device only.
class AppUser extends Equatable {
  /// Constructor
  const AppUser({
    required this.id,
    this.email,
    this.displayName,
    this.photoUrl,
  });

  /// Unique id given by the auth provider (Firebase uid)
  final String id;

  /// Account email, when the provider shares it
  final String? email;

  /// Name shown in the account screen
  final String? displayName;

  /// Profile picture URL
  final String? photoUrl;

  @override
  List<Object?> get props => [id, email, displayName, photoUrl];
}
