import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../form_widgets.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'registration_confirmation_screen.dart';

/// Collects account details and shows live email and password requirements.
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
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  /// Refreshes the requirement hints whenever one of their fields changes.
  void _onFieldChanged() {
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onFieldChanged);
    _passwordController.addListener(_onFieldChanged);
    _confirmPasswordController.addListener(_onFieldChanged);
  }

  @override
  void dispose() {
    _emailController.removeListener(_onFieldChanged);
    _passwordController.removeListener(_onFieldChanged);
    _confirmPasswordController.removeListener(_onFieldChanged);
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Checks that the confirmation is present and matches the password.
  String? _validateConfirmPassword(String? value) {
    final confirmPassword = value ?? '';
    if (confirmPassword.isEmpty) {
      return 'Confirm password is required.';
    }
    if (confirmPassword != _passwordController.text) {
      return 'Passwords do not match.';
    }
    return null;
  }

  /// Shows the confirmation screen only after every field passes validation.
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
                  'Join us today! Enter your details to get started.',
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
                const SizedBox(height: 6),
                _EmailRequirementsBox(email: _emailController.text),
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
                const SizedBox(height: 6),
                _PasswordRequirementsBox(password: _passwordController.text),
                const SizedBox(height: 24),
                const _FieldLabel('Confirm password:'),
                const SizedBox(height: 5),
                AppFormField(
                  icon: Icons.lock_outline,
                  hint: 'Confirm your password:',
                  controller: _confirmPasswordController,
                  textInputAction: TextInputAction.done,
                  validator: _validateConfirmPassword,
                  obscureText: _obscureConfirmPassword,
                  onToggleObscure: () => setState(
                    () => _obscureConfirmPassword = !_obscureConfirmPassword,
                  ),
                ),
                const SizedBox(height: 6),
                _ConfirmPasswordRequirementBox(
                  password: _passwordController.text,
                  confirmPassword: _confirmPasswordController.text,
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
                        text: 'By creating an account, you agree to our\n',
                      ),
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

/// Shows whether a single registration requirement has been met.
class _RequirementRow extends StatelessWidget {
  const _RequirementRow({required this.met, required this.text});

  final bool met;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = met ? Colors.green.shade700 : AppTheme.textMuted;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Row(
        children: [
          Icon(
            met ? Icons.check_circle_outline : Icons.radio_button_unchecked,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontSize: 11.5, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays live checks for the email name and domain.
class _EmailRequirementsBox extends StatelessWidget {
  const _EmailRequirementsBox({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final trimmed = email.trim();
    final parts = trimmed.split('@');
    final hasAtAndNoSpace =
        trimmed.isNotEmpty && !trimmed.contains(' ') && parts.length == 2;
    final localPart = hasAtAndNoSpace ? parts[0] : '';
    final domainPart = hasAtAndNoSpace ? parts[1] : '';

    final localValid = localPart.length >= 4 &&
        RegExp(r'^[A-Za-z][A-Za-z0-9._-]*[A-Za-z0-9_]$').hasMatch(localPart) &&
        !localPart.contains('..');
    final domainValid =
        RegExp(r'^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$')
            .hasMatch(domainPart);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RequirementRow(
          met: localValid,
          text: 'At least 4 characters before @ (e.g., shena.corpin)',
        ),
        _RequirementRow(
          met: hasAtAndNoSpace && domainValid,
          text: 'Valid domain format without spaces (e.g., @gmail.com)',
        ),
      ],
    );
  }
}

/// Displays live checks for password length and character requirements.
class _PasswordRequirementsBox extends StatelessWidget {
  const _PasswordRequirementsBox({required this.password});

  final String password;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RequirementRow(
          met: password.length >= 8,
          text: 'At least 8 characters',
        ),
        _RequirementRow(
          met: RegExp(r'[A-Z]').hasMatch(password),
          text: 'At least 1 uppercase letter (A–Z)',
        ),
        _RequirementRow(
          met: RegExp(r'\d').hasMatch(password),
          text: 'At least 1 number (0–9)',
        ),
        _RequirementRow(
          met: RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]').hasMatch(password),
          text: 'At least 1 special character (!@#\$%^&*...)',
        ),
      ],
    );
  }
}

/// Shows whether the confirmation field matches the password.
class _ConfirmPasswordRequirementBox extends StatelessWidget {
  const _ConfirmPasswordRequirementBox({
    required this.password,
    required this.confirmPassword,
  });

  final String password;
  final String confirmPassword;

  @override
  Widget build(BuildContext context) {
    final matches = confirmPassword.isNotEmpty && confirmPassword == password;
    return _RequirementRow(
      met: matches,
      text: 'Must match your password above',
    );
  }
}
