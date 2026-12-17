import 'package:flutter/material.dart';

/// Banner shown on the home screen while the app runs without an account.
class DemoModeBanner extends StatelessWidget {
  /// Constructor
  const DemoModeBanner({
    required this.onTap,
    this.message = defaultMessage,
    super.key,
  });

  /// Text shown to people without an account
  static const defaultMessage =
      'Demo mode: your cards are saved on this phone only. '
      'Create an account to keep them in the cloud.';

  /// Opens the account (or Premium) screen
  final VoidCallback onTap;

  /// Text of the banner
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.primaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: const Key('demo_mode_banner'),
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(Icons.cloud_outlined, color: colors.onPrimaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ),
              Icon(Icons.chevron_right, color: colors.onPrimaryContainer),
            ],
          ),
        ),
      ),
    );
  }
}
