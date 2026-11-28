import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/visitor.dart';
import '../../data/repositories/providers.dart';
import '../home/home_tab.dart' show homeRecentVisitorsProvider;
import '../logbook/logbook_tab.dart' show logbookVisitorsProvider;
import 'vendors_tab.dart';

Future<void> showRateDutyDialog(
  BuildContext context,
  WidgetRef ref,
  Visitor v,
) async {
  if (!v.isVendor) {
    return;
  }
  if (v.isRated) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('You have already submitted a rating for this visit.'),
        backgroundColor: AppColors.info,
      ),
    );
    return;
  }
  int stars = 5;
  final commentCtrl = TextEditingController();

  return showDialog(
    context: context,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.lg),
            ),
            title: Row(
              children: [
                const Icon(Icons.star_rounded, color: AppColors.warning, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Rate Service: ${v.name}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      'Duty / Purpose: ${v.purpose}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'How was the service performed at your home?',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textDarkSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      final s = index + 1;
                      return IconButton(
                        icon: Icon(
                          s <= stars
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppColors.warning,
                          size: 34,
                        ),
                        onPressed: () => setModalState(() => stars = s),
                      );
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentCtrl,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Comments (Optional)',
                      hintText: 'Share your feedback on their duty...',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Later / Skip'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.send_rounded, size: 16),
                label: const Text('Submit Rating'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  try {
                    final repo = ref.read(visitorRepositoryProvider);
                    await repo.rateVisitor(
                      vid: v.id,
                      stars: stars,
                      comment: commentCtrl.text.trim(),
                    );
                    ref.invalidate(vendorsListProvider);
                    ref.invalidate(logbookVisitorsProvider);
                    ref.invalidate(homeRecentVisitorsProvider);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Thank you! Rating submitted successfully.'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to submit rating: $e'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          );
        },
      );
    },
  );
}
