import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../data/library.dart';
import '../theme/app_theme.dart';
import 'bookshelf_screen.dart';

/// Confirms the entered details and lets the reader continue to the bookshelf.
class RegistrationConfirmationScreen extends StatelessWidget {
  const RegistrationConfirmationScreen({
    super.key,
    required this.username,
    required this.email,
  });

  final String username;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(29),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: BrandLogo(size: 80)),
              const SizedBox(height: 28),
              const Icon(
                Icons.check_circle_outline,
                color: AppTheme.primary,
                size: 72,
              ),
              const SizedBox(height: 20),
              const Text(
                'Registration complete!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Username: $username',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Email: $email',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your account is not connected to a backend yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppTheme.textMuted,
                ),
              ),
              const SizedBox(height: 32),
              PrimaryActionButton(
                text: 'GO TO BOOKSHELF',
                onPressed: () {
                  Library.instance.signInAs(username);
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const BookshelfScreen(),
                    ),
                    (route) => false,
                  );
                },
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Back to start'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
