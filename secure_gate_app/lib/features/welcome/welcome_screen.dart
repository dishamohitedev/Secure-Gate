import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/orb_background.dart';
import '../../shared/widgets/shield_logo.dart';
import '../../shared/widgets/glass_card.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDemo = ref.watch(demoModeProvider);

    return Scaffold(
      body: OrbBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 1),
                Center(
                  child: GestureDetector(
                    onLongPress: () {
                      ref.read(demoModeProvider.notifier).toggle();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isDemo
                                ? 'Switched to Online Backend Mode'
                                : 'Switched to Offline Demo Mode (Mock Data)',
                          ),
                          backgroundColor:
                              isDemo ? AppColors.info : AppColors.success,
                        ),
                      );
                    },
                    child: const ShieldLogo(size: 92),
                  ),
                ),
                const SizedBox(height: 20),
                Center(
                  child: GestureDetector(
                    onLongPress: () {
                      ref.read(demoModeProvider.notifier).toggle();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isDemo
                                ? 'Switched to Online Backend Mode'
                                : 'Switched to Offline Demo Mode (Mock Data)',
                          ),
                        ),
                      );
                    },
                    child: Column(
                      children: [
                        const Text(
                          'Secure Gate',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Choose your role to continue',
                          style: TextStyle(
                            fontSize: 14,
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? AppColors.textDarkSecondary
                                : AppColors.textLightSecondary,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        if (isDemo) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.success.withValues(alpha: 0.15),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                              border: Border.all(
                                  color: AppColors.success
                                      .withValues(alpha: 0.5)),
                            ),
                            child: const Text(
                              'DEMO MODE ACTIVE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.success,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const Spacer(flex: 2),

                // Role Options
                _RoleCard(
                  title: 'Security Guard',
                  subtitle: 'Walk-in entry, OTP verification & gate monitoring',
                  icon: Icons.security_rounded,
                  gradient: AppColors.guardGradient,
                  onTap: () => context.push('/login/guard'),
                ),
                const SizedBox(height: 14),

                _RoleCard(
                  title: 'Society Resident',
                  subtitle: 'Approve visitors, pre-register guests & lockers',
                  icon: Icons.home_rounded,
                  gradient: AppColors.residentGradient,
                  onTap: () => context.push('/login/resident'),
                ),
                const SizedBox(height: 14),

                _RoleCard(
                  title: 'Society Admin',
                  subtitle: 'Analytics, blacklist, audit logs & oversight',
                  icon: Icons.admin_panel_settings_rounded,
                  gradient: AppColors.adminGradient,
                  onTap: () => context.push('/login/admin'),
                ),

                const Spacer(flex: 1),
                Center(
                  child: Text(
                    'Tip: Long-press shield for offline Demo Mode',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.textDarkSecondary.withValues(alpha: 0.6)
                          : AppColors.textLightSecondary.withValues(alpha: 0.6),
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(AppRadii.md),
              boxShadow: [
                BoxShadow(
                  color: gradient.colors.first.withValues(alpha: 0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.textDarkSecondary
                        : AppColors.textLightSecondary,
                    fontFamily: 'Poppins',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.arrow_forward_ios_rounded,
              size: 16, color: AppColors.textDarkSecondary),
        ],
      ),
    );
  }
}
