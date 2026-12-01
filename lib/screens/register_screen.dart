import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../form_widgets.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'registration_confirmation_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => RegistrationConfirmationScreen(
            username: _usernameController.text.trim(),
            email: _emailController.text.trim(),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(29, 42, 29, 28),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: BrandLogo(size: 80)),
                const SizedBox(height: 20),
                const BrandName(),
                const SizedBox(height: 8),
                const Text(
                  'Create an account',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Join us today! Enter your detail to get started.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 32),
                const _FieldLabel('Username:'),
                const SizedBox(height: 5),
                AppFormField(
                  icon: Icons.person_outline,
                  hint: 'Enter your username:',
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  validator: usernameFieldValidator,
                ),
                const SizedBox(height: 24),
                const _FieldLabel('Email:'),
                const SizedBox(height: 5),
                AppFormField(
                  icon: Icons.mail_outline,
                  hint: 'Enter your email:',
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: emailFieldValidator,
                ),
                const SizedBox(height: 24),
                const _FieldLabel('Password:'),
                const SizedBox(height: 5),
                AppFormField(
                  icon: Icons.lock_outline,
                  hint: 'Enter your password:',
                  controller: _passwordController,
                  textInputAction: TextInputAction.next,
                  validator: passwordFieldValidator,
                  obscureText: _obscurePassword,
                  onToggleObscure: () => setState(
                    () => _obscurePassword = !_obscurePassword,
                  ),
                ),
                const SizedBox(height: 24),
                const _FieldLabel('Confirm password:'),
                const SizedBox(height: 5),
                AppFormField(
                  icon: Icons.lock_outline,
                  hint: 'Confirm your password:',
                  textInputAction: TextInputAction.done,
                  validator: (value) {
                    final requiredError =
                        requiredFieldValidator(value, 'Confirm password');
                    if (requiredError != null) {
                      return requiredError;
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match.';
                    }
                    return null;
                  },
                  obscureText: _obscureConfirmPassword,
                  onToggleObscure: () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  ),
                ),
                const SizedBox(height: 16),
                const Text.rich(
                  TextSpan(
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      color: AppTheme.textMuted,
                    ),
                    children: [
                      TextSpan(
                          text: 'By creating an account, you agree to our\n'),
                      TextSpan(
                        text: 'Terms & Conditions . Privacy Policy.',
                        style: TextStyle(color: AppTheme.primary),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 14),
                PrimaryActionButton(
                  text: 'CREATE ACCOUNT',
                  onPressed: _submit,
                ),
                const SizedBox(height: 12),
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
