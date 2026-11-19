import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_translations.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/orb_background.dart';
import '../../shared/widgets/shield_logo.dart';
import '../../shared/widgets/glass_card.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tr = ref.watch(translationsProvider);

    return Scaffold(
      body: OrbBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 1),
                const Center(
                  child: ShieldLogo(size: 92),
                ),
                const SizedBox(height: 20),
                Center(
                  child: Column(
                    children: [
                      Text(
                        tr.appName,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        tr.chooseRole,
                        style: TextStyle(
                          fontSize: 14,
                          color: Theme.of(context).brightness ==
                                  Brightness.dark
                              ? AppColors.textDarkSecondary
                              : AppColors.textLightSecondary,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(flex: 2),

                // Role Options
                _RoleCard(
                  title: tr.securityGuard,
                  icon: Icons.security_rounded,
                  gradient: AppColors.guardGradient,
                  onTap: () => context.push('/login/guard'),
                ),
                const SizedBox(height: 14),

                _RoleCard(
                  title: tr.societyResident,
                  icon: Icons.home_rounded,
                  gradient: AppColors.residentGradient,
                  onTap: () => context.push('/login/resident'),
                ),
                const SizedBox(height: 14),

                _RoleCard(
                  title: tr.societyAdmin,
                  icon: Icons.admin_panel_settings_rounded,
                  gradient: AppColors.adminGradient,
                  onTap: () => context.push('/login/admin'),
                ),

                const Spacer(flex: 1),
                Center(
                  child: Text(
                    tr.tagline,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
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
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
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
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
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
