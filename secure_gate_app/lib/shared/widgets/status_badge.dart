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
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = AppColors.success;
        label = 'ACTIVE';
        break;
      case 'exited':
        bg = AppColors.textDarkSecondary.withValues(alpha: 0.15);
        fg = AppColors.textDarkSecondary;
        label = 'EXITED';
        break;
      case 'waiting':
        bg = AppColors.warning.withValues(alpha: 0.15);
        fg = AppColors.warning;
        label = 'WAITING';
        break;
      case 'approved':
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = AppColors.success;
        label = 'APPROVED';
        break;
      case 'denied':
        bg = AppColors.error.withValues(alpha: 0.15);
        fg = AppColors.error;
        label = 'DENIED';
        break;
      case 'occupied':
        bg = AppColors.primary.withValues(alpha: 0.15);
        fg = AppColors.primary;
        label = 'OCCUPIED';
        break;
      case 'available':
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = AppColors.success;
        label = 'AVAILABLE';
        break;
      case 'pending':
        bg = AppColors.warning.withValues(alpha: 0.15);
        fg = AppColors.warning;
        label = 'PENDING';
        break;
      case 'used':
        bg = AppColors.textDarkSecondary.withValues(alpha: 0.15);
        fg = AppColors.textDarkSecondary;
        label = 'USED';
        break;
      default:
        bg = AppColors.primary.withValues(alpha: 0.15);
        fg = AppColors.primary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: fg.withValues(alpha: 0.4), width: 1),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFamily: 'Poppins',
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
