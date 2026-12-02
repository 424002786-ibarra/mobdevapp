import 'package:flutter/material.dart';

import '../brand_widgets.dart';
import '../theme/app_theme.dart';

/// Displays the app logo and name while the splash route is shown.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment(0, -0.25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandLogo(size: 100),
              SizedBox(height: 18),
              BrandName(),
              Text(
                'Connect,Share,Discover',
                style: TextStyle(fontSize: 13, color: AppTheme.textDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
