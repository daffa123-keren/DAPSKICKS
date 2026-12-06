import 'package:flutter/material.dart';

import '../config/theme.dart';
import '../widgets/store_widgets.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key, this.message, this.onRetry, this.onSignOut});

  final String? message;
  final VoidCallback? onRetry;
  final VoidCallback? onSignOut;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.82, end: 1),
                  duration: const Duration(milliseconds: 650),
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    alignment: Alignment.center,
                    child: const DapkicksLogo(compact: true, light: true),
                  ),
                ),
                const SizedBox(height: 22),
                const Text(
                  'DAPKICKS',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'STEP INTO YOUR NEXT',
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                if (message == null) ...[
                  const SizedBox(height: 28),
                  const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ] else ...[
                  const SizedBox(height: 20),
                  Text(message!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Coba lagi'),
                  ),
                  if (onSignOut != null)
                    TextButton(
                      onPressed: onSignOut,
                      child: const Text('Login dengan akun lain'),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
