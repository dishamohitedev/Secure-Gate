import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/locker.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';

final lockersListProvider =
    FutureProvider.autoDispose<List<Locker>>((ref) async {
  final repo = ref.watch(lockerRepositoryProvider);
  return repo.getLockers();
});

class LockersTab extends ConsumerWidget {
  const LockersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lockersAsync = ref.watch(lockersListProvider);
    final user = ref.watch(currentUserProvider).value;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(lockersListProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'Parcel Lockers',
              actionLabel: 'Refresh',
              onAction: () => ref.invalidate(lockersListProvider),
            ),
            const SizedBox(height: 8),

            lockersAsync.when(
              data: (lockers) {
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: lockers.length,
                  itemBuilder: (context, index) {
                    final l = lockers[index];
                    final isMyFlat = user?.isResident == true &&
                        l.resident?.toUpperCase() ==
                            user?.flat.toUpperCase();

                    return GlassCard(
                      padding: const EdgeInsets.all(12),
                      borderColor: l.isOccupied
                          ? (isMyFlat ? AppColors.primary : AppColors.warning)
                          : AppColors.success.withValues(alpha: 0.5),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  'Locker #${l.id}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    fontFamily: 'Poppins',
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              StatusBadge(status: l.status),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (l.isOccupied) ...[
                                Text(
                                  l.resident != null
                                      ? 'Flat ${l.resident}'
                                      : 'Occupied',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (l.code != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(
                                          AppRadii.sm),
                                    ),
                                    child: Text(
                                      'Code: ${l.code}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.primary,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                  )
                                else
                                  const Text(
                                    'Code: ****',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDarkSecondary,
                                    ),
                                  ),
                              ] else
                                const Text(
                                  'Ready for parcel assignment',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textDarkSecondary,
                                  ),
                                ),
                            ],
                          ),

                          // Action button
                          if (l.isAvailable &&
                              (user?.isGuard == true ||
                                  user?.isAdmin == true)) ...[
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () =>
                                    _showAssignDialog(context, ref, l.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.guardPrimary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8),
                                ),
                                child: const Text(
                                  'Assign',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ] else if (l.isOccupied &&
                              (user?.isGuard == true ||
                                  user?.isAdmin == true ||
                                  isMyFlat)) ...[
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                onPressed: () async {
                                  final repo =
                                      ref.read(lockerRepositoryProvider);
                                  await repo.releaseLocker(l.id);
                                  ref.invalidate(lockersListProvider);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Locker released!'),
                                      ),
                                    );
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.error,
                                  side:
                                      const BorderSide(color: AppColors.error),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 8),
                                ),
                                child: Text(
                                  isMyFlat ? "Collected" : 'Release',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ],
        ),
      ),
    );
  }

  void _showAssignDialog(BuildContext context, WidgetRef ref, int lockerId) {
    final flatController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Assign Locker #$lockerId'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: flatController,
              validator: (v) => Validators.required(v, 'Resident Flat'),
              decoration: const InputDecoration(
                labelText: 'Resident Flat (e.g. A-101)',
                prefixIcon: Icon(Icons.home_outlined),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final repo = ref.read(lockerRepositoryProvider);
                final code = await repo.assignLocker(
                  lockerId,
                  flatController.text.trim(),
                );
                ref.invalidate(lockersListProvider);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (alertCtx) => AlertDialog(
                      title: const Text('Locker Assigned!'),
                      content: Text(
                        'Locker #$lockerId has been locked with 4-digit code:\n\n$code\n\nThe resident can now unlock it.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(alertCtx),
                          child: const Text('Done'),
                        ),
                      ],
                    ),
                  );
                }
              },
              child: const Text('Assign'),
            ),
          ],
        );
      },
    );
  }
}
