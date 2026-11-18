import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class ShieldLogo extends StatelessWidget {
  final double size;
  final bool animate;

  const ShieldLogo({
    super.key,
    this.size = 72,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.brandGradient,
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: size * 0.35,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Icon(
          Icons.shield_outlined,
          color: AppColors.darkBg,
          size: size * 0.55,
        ),
      ),
    );
  }
}
