import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color? accentColor;
  final VoidCallback? onTap;
  final Widget? trailingIcon;
  final bool hasWaveBg;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    this.accentColor,
    this.onTap,
    this.trailingIcon,
    this.hasWaveBg = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = accentColor ?? const Color(0xFF00E5BE);

    // Active Visitors card in mockup has rich gradient background
    final cardBg = hasWaveBg
        ? (isDark
            ? const LinearGradient(
                colors: [Color(0xFF0F3932), Color(0xFF08221E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFF00C69B), Color(0xFF0A9375)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ))
        : null;

    final solidBg = hasWaveBg
        ? null
        : (isDark ? AppColors.darkCard : AppColors.lightSurface);

    final titleColor = hasWaveBg
        ? Colors.white.withValues(alpha: 0.9)
        : (isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary);

    final valueColor = hasWaveBg
        ? Colors.white
        : (isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary);

    return Container(
      decoration: BoxDecoration(
        color: solidBg,
        gradient: cardBg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(
          color: hasWaveBg
              ? Colors.transparent
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.3)
                : const Color(0xFF00E5BE).withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: Stack(
            children: [
              // Decorative subtle cityscape/wave background watermark
              Positioned(
                right: -8,
                bottom: -6,
                child: Opacity(
                  opacity: isDark ? 0.08 : 0.05,
                  child: Icon(
                    Icons.location_city_rounded,
                    size: 74,
                    color: color,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: hasWaveBg
                                ? Colors.white.withValues(alpha: 0.2)
                                : color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Icon(
                            icon,
                            color: hasWaveBg ? Colors.white : color,
                            size: 18,
                          ),
                        ),
                        ?trailingIcon,
                      ],
                    ),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: titleColor,
                              fontFamily: 'Poppins',
                            ),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              value,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: valueColor,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
