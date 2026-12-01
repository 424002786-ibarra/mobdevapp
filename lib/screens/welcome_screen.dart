import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Offers the main paths into the app: registration, login, and social sign-in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 28),
              // The badges sit on top of the welcome illustration.
              SizedBox(
                height: screenWidth * 0.59,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/people at the back.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                    Positioned(
                      top: 0,
                      left: screenWidth * 0.31,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF514B),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.favorite,
                          color: Colors.white,
                          size: 27,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 14,
                      right: screenWidth * 0.22,
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: const Color(0xFF4C83F4),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.image,
                          color: Colors.white,
                          size: 27,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'WELCOME!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                ),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 34),
                child: Text(
                  'Join thousands of users sharing\ncontent and connecting every day.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: AppTheme.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 38),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: PrimaryActionButton(
                  text: 'GET STARTED',
                  onPressed: () => _openRegister(context),
                ),
              ),
              const SizedBox(height: 18),
              const _OrDivider(),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: Column(
                  children: [
                    _SocialButton(
                      label: 'Continue with Google',
                      image: 'assets/images/google-color.png',
                      onPressed: () => _showAuthUnavailable(context, 'Google'),
                    ),
                    const SizedBox(height: 14),
                    _SocialButton(
                      label: 'Continue with Github',
                      image: 'assets/images/github.png',
                      onPressed: () => _showAuthUnavailable(context, 'GitHub'),
                    ),
                    const SizedBox(height: 14),
                    _SocialButton(
                      label: 'Continue with Facebook',
                      image: 'assets/images/facebook-logo.png',
                      onPressed: () =>
                          _showAuthUnavailable(context, 'Facebook'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 48),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Already have an Account',
                    style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const LoginScreen(),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: const Text('Login'),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reusable provider button; its action explains when sign-in is unavailable.
class _SocialButton extends StatelessWidget {
  const _SocialButton({
    required this.label,
    required this.image,
    required this.onPressed,
  });

  final String label;
  final String image;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 46,
      width: double.infinity,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: AppTheme.textDark,
          backgroundColor: AppTheme.inputBackground,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
        ),
        child: Row(
          children: [
            Image.asset(image, width: 32, height: 32, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textDark,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens registration while keeping the welcome screen underneath it.
void _openRegister(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
  );
}

/// Explains that this provider is not connected to an authentication service yet.
void _showAuthUnavailable(BuildContext context, String provider) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$provider sign-in is not configured yet.')),
  );
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(child: Divider(color: AppTheme.textMuted, thickness: 0.7)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 28),
          child: Text(
            'OR',
            style: TextStyle(fontSize: 12, color: AppTheme.textDark),
          ),
        ),
        Expanded(child: Divider(color: AppTheme.textMuted, thickness: 0.7)),
      ],
    );
  }
}
