import 'dart:async';

import 'package:fliplearnai/core/errors/failures.dart';
import 'package:fliplearnai/core/usecases/usecase.dart';
import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/domain/repositories/auth_repository.dart';
import 'package:fliplearnai/features/auth/domain/usecases/delete_account.dart';
import 'package:fliplearnai/features/auth/domain/usecases/sign_in_with_google.dart';
import 'package:fliplearnai/features/auth/domain/usecases/sign_out.dart';
import 'package:mobx/mobx.dart';

part 'auth_store.g.dart';

/// MobX store for the account (sign-in) feature.
///
/// When nobody is signed in the app runs in demo mode: everything works
/// and flashcards stay on the device.
class AuthStore = _AuthStoreBase with _$AuthStore;

abstract class _AuthStoreBase with Store {
  /// Constructor
  _AuthStoreBase({
    required AuthRepository repository,
    required SignInWithGoogle signInWithGoogleUseCase,
    required SignOut signOutUseCase,
    required DeleteAccount deleteAccountUseCase,
  })  : _repository = repository,
        _signInWithGoogle = signInWithGoogleUseCase,
        _signOut = signOutUseCase,
        _deleteAccount = deleteAccountUseCase;

  final AuthRepository _repository;
  final SignInWithGoogle _signInWithGoogle;
  final SignOut _signOut;
  final DeleteAccount _deleteAccount;
  StreamSubscription<AppUser?>? _subscription;

  /// Signed-in user, or null in demo mode
  @observable
  AppUser? currentUser;

  /// Whether an account action is running
  @observable
  bool isLoading = false;

  /// Last error to show, if any
  @observable
  String? errorMessage;

  /// True when the user has an account and is signed in
  @computed
  bool get isSignedIn => currentUser != null;

  /// True when the app is used without an account
  @computed
  bool get isDemoMode => currentUser == null;

  /// Starts listening to sign-in changes. Call once at startup.
  @action
  void initialize() {
    currentUser = _repository.currentUser;
    _subscription ??= _repository.authStateChanges().listen(_onAuthChanged);
  }

  @action
  void _onAuthChanged(AppUser? user) {
    currentUser = user;
  }

  /// Signs in with Google. Returns true on success.
  @action
  Future<bool> signInWithGoogle() async {
    return _run(() async {
      final result = await _signInWithGoogle(const NoParams());
      return result.fold(_handleFailure, (user) {
        currentUser = user;
        return true;
      });
    });
  }

  /// Signs out and returns to demo mode
  @action
  Future<bool> signOut() async {
    return _run(() async {
      final result = await _signOut(const NoParams());
      return result.fold(_handleFailure, (_) {
        currentUser = null;
        return true;
      });
    });
  }

  /// Deletes the account. Flashcards on the device are kept.
  @action
  Future<bool> deleteAccount() async {
    return _run(() async {
      final result = await _deleteAccount(const NoParams());
      return result.fold(_handleFailure, (_) {
        currentUser = null;
        return true;
      });
    });
  }

  /// Shows an error raised by another part of the account flow
  @action
  void showError(String message) {
    errorMessage = message;
  }

  /// Clears the current error
  @action
  void clearError() => errorMessage = null;

  /// Stops listening to sign-in changes
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  Future<bool> _run(Future<bool> Function() action) async {
    isLoading = true;
    errorMessage = null;
    try {
      return await action();
    } finally {
      isLoading = false;
    }
  }

  bool _handleFailure(Failure failure) {
    // A canceled Google dialog is the user's choice, not an error.
    final canceled = failure is AuthFailure && failure.code == 'canceled';
    errorMessage = canceled ? null : failure.message;
    return false;
  }
}
