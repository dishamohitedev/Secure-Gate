import 'package:flutter/material.dart';
import '../../core/theme/tokens.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label = status.toUpperCase();

    switch (status.toLowerCase()) {
      case 'active':
        bg = const Color(0xFF00E5BE).withValues(alpha: 0.18);
        fg = const Color(0xFF00E5BE);
        label = 'ACTIVE';
        break;
      case 'left_flat':
      case 'left flat':
      case 'departing':
        bg = AppColors.warning.withValues(alpha: 0.2);
        fg = AppColors.warning;
        label = 'LEFT FLAT';
        break;
      case 'exited':
        bg = AppColors.textDarkSecondary.withValues(alpha: 0.15);
        fg = AppColors.textDarkSecondary;
        label = 'EXITED';
        break;
      case 'waiting':
        bg = AppColors.warning.withValues(alpha: 0.18);
        fg = AppColors.warning;
        label = 'WAITING';
        break;
      case 'approved':
        bg = const Color(0xFF00E5BE).withValues(alpha: 0.18);
        fg = const Color(0xFF00E5BE);
        label = 'APPROVED';
        break;
      case 'denied':
        bg = AppColors.error.withValues(alpha: 0.18);
        fg = AppColors.error;
        label = 'DENIED';
        break;
      case 'occupied':
        bg = AppColors.primary.withValues(alpha: 0.18);
        fg = AppColors.primary;
        label = 'OCCUPIED';
        break;
      case 'available':
        bg = const Color(0xFF00E5BE).withValues(alpha: 0.18);
        fg = const Color(0xFF00E5BE);
        label = 'AVAILABLE';
        break;
      case 'pending':
        bg = AppColors.warning.withValues(alpha: 0.18);
        fg = AppColors.warning;
        label = 'PENDING';
        break;
      case 'used':
        bg = AppColors.textDarkSecondary.withValues(alpha: 0.15);
        fg = AppColors.textDarkSecondary;
        label = 'USED';
        break;
      case 'guard':
        bg = const Color(0xFF00E5BE).withValues(alpha: 0.22);
        fg = const Color(0xFF00E5BE);
        label = 'GUARD';
        break;
      default:
        bg = AppColors.primary.withValues(alpha: 0.18);
        fg = AppColors.primary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          fontFamily: 'Poppins',
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
