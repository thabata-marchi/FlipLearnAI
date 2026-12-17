import 'package:fliplearnai/features/auth/domain/entities/app_user.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:fliplearnai/features/premium/presentation/cloud_sync_coordinator.dart';
import 'package:fliplearnai/features/premium/presentation/pages/premium_page.dart';
import 'package:fliplearnai/features/premium/presentation/stores/premium_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

/// Account screen: sign in with Google, sign out, or delete the account.
class AccountPage extends StatefulWidget {
  /// Constructor
  const AccountPage({super.key, this.store, this.premiumStore});

  /// Store override for tests; defaults to the registered [AuthStore]
  final AuthStore? store;

  /// Store override for tests; defaults to the registered [PremiumStore]
  final PremiumStore? premiumStore;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  late final AuthStore _store;
  PremiumStore? _premium;

  @override
  void initState() {
    super.initState();
    final getIt = GetIt.instance;
    _store = widget.store ?? getIt<AuthStore>();
    _premium = widget.premiumStore ??
        (getIt.isRegistered<PremiumStore>() ? getIt<PremiumStore>() : null);
  }

  void _openPremium() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PremiumPage()),
    );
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
    final getIt = GetIt.instance;
    final deleted = getIt.isRegistered<CloudSyncCoordinator>()
        ? await getIt<CloudSyncCoordinator>().deleteAccountAndCloudData()
        : await _store.deleteAccount();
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
      Card(
        child: ListTile(
          key: const Key('premium_tile'),
          leading: const Icon(Icons.workspace_premium),
          title: const Text('Premium'),
          subtitle: Text(
            _premium?.isPremium ?? false
                ? 'Active: your cards are backed up in the cloud.'
                : 'Back up your cards in the cloud.',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: _openPremium,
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
