import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

/// Account screen: sign in with Google, sign out, or delete the account.
class AccountPage extends StatefulWidget {
  /// Constructor
  const AccountPage({super.key, this.store});

  /// Store override for tests; defaults to the registered [AuthStore]
  final AuthStore? store;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final AuthStore _store;

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? GetIt.instance<AuthStore>();
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'Your account and its cloud data will be deleted. '
          'Cards saved on this phone stay here.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const Key('confirm_delete_account'),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final deleted = await _store.deleteAccount();
    if (deleted && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account deleted')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Account')),
      body: Observer(
        builder: (_) {
          final user = _store.currentUser;
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (user == null) ..._signedOut() else ..._signedIn(user),
              if (_store.errorMessage != null) ...[
                const SizedBox(height: 16),
                Text(
                  _store.errorMessage!,
                  key: const Key('account_error'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _signedOut() {
    return [
      const Icon(Icons.cloud_outlined, size: 64),
      const SizedBox(height: 16),
      Text(
        'Keep your flashcards safe',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 8),
      const Text(
        'You are using the demo. Everything works, but cards are saved '
        'on this phone only. Create an account with Google to get cloud '
        'backup with Premium.',
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 24),
      FilledButton.icon(
        key: const Key('google_sign_in_button'),
        onPressed: _store.isLoading ? null : _store.signInWithGoogle,
        icon: _store.isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.login),
        label: const Text('Continue with Google'),
      ),
    ];
  }

  List<Widget> _signedIn(AppUser user) {
    final photoUrl = user.photoUrl;
    return [
      CircleAvatar(
        radius: 36,
        backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
        child: photoUrl == null ? const Icon(Icons.person, size: 36) : null,
      ),
      const SizedBox(height: 12),
      Text(
        user.displayName ?? 'Signed in',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      if (user.email != null) Text(user.email!, textAlign: TextAlign.center),
      const SizedBox(height: 24),
      const Card(
        child: ListTile(
          leading: Icon(Icons.workspace_premium),
          title: Text('Premium'),
          subtitle: Text('Cloud backup and sync for your cards. Coming soon.'),
        ),
      ),
      const SizedBox(height: 24),
      OutlinedButton.icon(
        key: const Key('sign_out_button'),
        onPressed: _store.isLoading ? null : _store.signOut,
        icon: const Icon(Icons.logout),
        label: const Text('Sign out'),
      ),
      const SizedBox(height: 8),
      TextButton(
        key: const Key('delete_account_button'),
        onPressed: _store.isLoading ? null : _confirmDelete,
        style: TextButton.styleFrom(
          foregroundColor: Theme.of(context).colorScheme.error,
        ),
        child: const Text('Delete account'),
      ),
    ];
  }
}
