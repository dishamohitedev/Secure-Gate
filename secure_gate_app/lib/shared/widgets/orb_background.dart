import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class OrbBackground extends StatelessWidget {
  final Widget child;

  const OrbBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Stack(
      children: [
        Positioned(
          top: -120,
          right: -80,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isDark ? AppColors.primary : AppColors.secondary)
                  .withValues(alpha: isDark ? 0.12 : 0.08),
            ),
          ),
        ),
        Positioned(
          bottom: 100,
          left: -100,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (isDark ? AppColors.secondary : AppColors.primary)
                  .withValues(alpha: isDark ? 0.08 : 0.06),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
