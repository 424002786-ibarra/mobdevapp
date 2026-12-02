import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../data/library.dart';
import '../form_widgets.dart';
import '../theme/app_theme.dart';
import 'bookshelf_screen.dart';
import 'register_screen.dart';

/// Collects login details and opens the bookshelf after local validation.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Validates the form and continues with the entered name or email.
  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      // No backend yet: any valid email/password opens the bookshelf.
      Library.instance.signInAs(_emailController.text.trim());
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const BookshelfScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(29, 48, 29, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BrandLogo(size: 90)),
                const SizedBox(height: 29),
                const BrandName(),
                const SizedBox(height: 9),
                const Text(
                  'Login to your account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Welcome back! Please Enter your detail.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 32),
                const _FieldLabel('Email:'),
                const SizedBox(height: 5),
                AppFormField(
                  controller: _emailController,
                  icon: Icons.mail_outline,
                  hint: 'Enter your email:',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: emailFieldValidator,
                ),
                const SizedBox(height: 24),
                const _FieldLabel('Password:'),
                const SizedBox(height: 5),
                AppFormField(
                  controller: _passwordController,
                  icon: Icons.lock_outline,
                  hint: 'Enter your password:',
                  textInputAction: TextInputAction.done,
                  validator: passwordFieldValidator,
                  obscureText: _obscurePassword,
                  onToggleObscure: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (value) =>
                          setState(() => _rememberMe = value ?? false),
                      activeColor: AppTheme.primary,
                      visualDensity: VisualDensity.compact,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    const SizedBox(width: 4),
                    const Text(
                      'Remember me:',
                      style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () =>
                          _showUnavailableMessage(context, 'Password recovery'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        padding: EdgeInsets.zero,
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Forgot password?',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 27),
                PrimaryActionButton(
                  text: 'LOGIN',
                  onPressed: _submit,
                ),
                const SizedBox(height: 35),
                const _OrDivider(),
                const SizedBox(height: 34),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _SocialIcon(
                      image: 'assets/images/google-color.png',
                      provider: 'Google',
                    ),
                    _SocialIcon(
                      image: 'assets/images/github.png',
                      provider: 'GitHub',
                    ),
                    _SocialIcon(
                      image: 'assets/images/facebook-logo.png',
                      provider: 'Facebook',
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "Don't have an Account",
                      style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text('Register'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppTheme.textDark,
      ),
    );
  }
}

/// Displays a social sign-in icon and its unavailable-service message.
class _SocialIcon extends StatelessWidget {
  const _SocialIcon({required this.image, required this.provider});

  final String image;
  final String provider;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 46,
      height: 46,
      decoration: const BoxDecoration(
        color: AppTheme.inputBackground,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: '$provider sign-in',
        onPressed: () => _showUnavailableMessage(
          context,
          '$provider sign-in',
        ),
        padding: const EdgeInsets.all(9),
        constraints: const BoxConstraints.tightFor(width: 46, height: 46),
        icon: Image.asset(image, fit: BoxFit.contain),
      ),
    );
  }
}

/// Shows a message for actions that need a backend which is not configured.
void _showUnavailableMessage(BuildContext context, String action) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$action is not configured yet.')),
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
