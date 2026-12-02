import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

/// A shared text field with optional validation and password visibility control.
class AppFormField extends StatelessWidget {
  const AppFormField({
    super.key,
    required this.icon,
    required this.hint,
    this.controller,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.obscureText = false,
    this.onToggleObscure,
  });

  final IconData icon;
  final String hint;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final bool obscureText;
  final VoidCallback? onToggleObscure;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      validator: validator,
      obscureText: obscureText,
      autocorrect: false,
      style: const TextStyle(fontSize: 12, color: AppTheme.textDark),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
        filled: true,
        fillColor: AppTheme.inputBackground,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        prefixIcon: Icon(icon, size: 21, color: AppTheme.textDark),
        prefixIconConstraints:
            const BoxConstraints(minWidth: 48, minHeight: 45),
        suffixIcon: onToggleObscure == null
            ? null
            : IconButton(
                tooltip: obscureText ? 'Show password' : 'Hide password',
                onPressed: onToggleObscure,
                icon: Icon(
                  obscureText
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 17,
                ),
              ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppTheme.primary, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.red, width: 1.2),
        ),
      ),
    );
  }
}

/// Returns an error when a required value is missing.
String? requiredFieldValidator(String? value, String label) {
  if (value == null || value.trim().isEmpty) {
    return '$label is required.';
  }
  return null;
}

String? usernameFieldValidator(String? value) {
  return requiredFieldValidator(value, 'Username');
}

/// Applies the app's minimum length and character rules to a password.
String? passwordFieldValidator(String? value) {
  final password = value ?? '';
  if (password.isEmpty) {
    return 'Password is required.';
  }
  if (password.length < 8) {
    return 'Password must be at least 8 characters.';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must include at least one uppercase letter.';
  }
  if (!RegExp(r'\d').hasMatch(password)) {
    return 'Password must include at least one number.';
  }
  if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]').hasMatch(password)) {
    return 'Password must include at least one special character.';
  }
  return null;
}

/// Checks that an email has an allowed username and a valid domain.
String? emailFieldValidator(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) {
    return 'Email is required.';
  }
  if (email.contains(' ')) {
    return 'Email must not contain spaces.';
  }

  final parts = email.split('@');
  if (parts.length != 2) {
    return 'Please enter a valid email address.';
  }

  final localPart = parts[0];
  final domainPart = parts[1];

  if (localPart.length < 4) {
    return 'Email username before @ must be at least 4 characters.';
  }
  if (!RegExp(r'^[A-Za-z][A-Za-z0-9._-]*[A-Za-z0-9_]$').hasMatch(localPart) ||
      localPart.contains('..')) {
    return 'Please enter a valid email username before @.';
  }
  if (!RegExp(r'^[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}$')
      .hasMatch(domainPart)) {
    return 'Please enter a valid email domain (e.g., name@gmail.com).';
  }

  return null;
}
