import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/local_auth.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/orb_background.dart';
import '../../shared/widgets/shield_logo.dart';
import '../../core/theme/tokens.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _checkAuth();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;

    final tokenStore = ref.read(tokenStoreProvider);
    final hasToken = await tokenStore.hasToken();

    if (!hasToken) {
      if (mounted) context.go('/welcome');
      return;
    }

    // Biometric check if enabled
    final prefs = ref.read(prefsProvider);
    if (prefs.biometricEnabled) {
      final auth = LocalAuthentication();
      final canBio = await auth.canCheckBiometrics;
      if (canBio) {
        final didAuth = await auth.authenticate(
          localizedReason: 'Authenticate to access Secure Gate',
        );
        if (!didAuth) return;
      }
    }

    try {
      final user = await ref.read(currentUserProvider.future).timeout(
            const Duration(seconds: 4),
            onTimeout: () => null,
          );
      if (user != null && mounted) {
        context.go('/shell');
        return;
      }
    } catch (_) {}

    if (mounted) context.go('/welcome');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OrbBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const ShieldLogo(size: 96),
              const SizedBox(height: 24),
              const Text(
                'SECURE GATE',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Gate Security & Anomaly Detection',
                style: TextStyle(
                  fontSize: 13,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.textDarkSecondary
                      : AppColors.textLightSecondary,
                  fontFamily: 'Poppins',
                ),
              ),
              const SizedBox(height: 48),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
