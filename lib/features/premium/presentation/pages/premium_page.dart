import 'package:fliplearnai/features/auth/presentation/pages/account_page.dart';
import 'package:fliplearnai/features/auth/presentation/stores/auth_store.dart';
import 'package:fliplearnai/features/premium/presentation/stores/premium_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:get_it/get_it.dart';

/// Purchase screen for Premium (cloud backup of flashcards).
class PremiumPage extends StatefulWidget {
  /// Constructor
  const PremiumPage({super.key, this.premiumStore, this.authStore});

  /// Store override for tests
  final PremiumStore? premiumStore;

  /// Store override for tests
  final AuthStore? authStore;

  @override
  State<PremiumPage> createState() => _PremiumPageState();
}

class _PremiumPageState extends State<PremiumPage> {
  late final PremiumStore _premium;
  late final AuthStore _auth;

  @override
  void initState() {
    super.initState();
    _premium = widget.premiumStore ?? GetIt.instance<PremiumStore>();
    _auth = widget.authStore ?? GetIt.instance<AuthStore>();
    _premium.loadOffer();
  }

  Future<void> _buy() async {
    final ok = await _premium.purchase();
    if (ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Premium unlocked. Saving your cards…')),
      );
    }
  }

  void _openAccount() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const AccountPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Premium')),
      body: Observer(
        builder: (_) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Icon(Icons.workspace_premium, size: 64),
            const SizedBox(height: 16),
            Text(
              'FlipLearnAI Premium',
              textAlign: TextAlign.center,
              style: textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            const _Benefit('Your flashcards saved in the cloud'),
            const _Benefit('Change phones without losing anything'),
            const _Benefit('Same cards on all your devices'),
            const _Benefit('One-time purchase, no subscription'),
            const SizedBox(height: 24),
            ..._actions(),
            if (_premium.errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                _premium.errorMessage!,
                key: const Key('premium_error'),
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _actions() {
    if (_premium.isPremium) {
      return const [
        ListTile(
          key: Key('premium_active'),
          leading: Icon(Icons.check_circle, color: Colors.green),
          title: Text('Premium is active'),
          subtitle: Text('Your cards are backed up in the cloud.'),
        ),
      ];
    }
    if (!_auth.isSignedIn) {
      return [
        const Text(
          'Sign in first so your purchase and cards stay with your '
          'account.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('premium_sign_in_button'),
          onPressed: _openAccount,
          child: const Text('Sign in with Google'),
        ),
      ];
    }
    final price = _premium.offer?.priceLabel;
    return [
      FilledButton(
        key: const Key('buy_premium_button'),
        onPressed: _premium.isLoading ? null : _buy,
        child: _premium.isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(price == null ? 'Unlock Premium' : 'Unlock for $price'),
      ),
      const SizedBox(height: 8),
      TextButton(
        key: const Key('restore_purchase_button'),
        onPressed: _premium.isLoading ? null : _premium.restore,
        child: const Text('Restore purchase'),
      ),
    ];
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: const Icon(Icons.check),
      title: Text(text),
    );
  }
}
