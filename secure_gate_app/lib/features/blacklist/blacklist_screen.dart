import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/blacklist_item.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/empty_state.dart';

final blacklistProvider =
    FutureProvider.autoDispose<List<BlacklistItem>>((ref) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  return repo.getBlacklist();
});

class BlacklistScreen extends ConsumerWidget {
  const BlacklistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listAsync = ref.watch(blacklistProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Society Blacklist'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddDialog(context, ref),
        backgroundColor: AppColors.error,
        icon: const Icon(Icons.person_add_disabled_rounded, color: Colors.white),
        label: const Text(
          'Add to Blacklist',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(blacklistProvider),
        child: listAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.check_circle_outline_rounded,
                title: 'No Blacklisted Entries',
                message: 'No individuals or phones are currently blacklisted.',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return GlassCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  borderColor: AppColors.error.withValues(alpha: 0.4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.block_rounded,
                                  color: AppColors.error, size: 18),
                              const SizedBox(width: 8),
                              Text(
                                item.phone,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Reason: ${item.reason}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textDarkSecondary,
                            ),
                          ),
                          if (item.date != null)
                            Text(
                              'Date: ${item.date}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textDarkSecondary,
                              ),
                            ),
                        ],
                      ),
                      if (item.id != null)
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.error),
                          onPressed: () async {
                            final repo = ref.read(analyticsRepositoryProvider);
                            await repo.deleteBlacklist(item.id!);
                            ref.invalidate(blacklistProvider);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('Removed from blacklist')),
                              );
                            }
                          },
                        ),
                    ],
                  ),
                );
              },
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context, WidgetRef ref) {
    final phoneCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Blacklist Phone'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: phoneCtrl,
                  validator: Validators.phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: '10-digit Phone',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonCtrl,
                  validator: (v) => Validators.required(v, 'Reason'),
                  decoration: const InputDecoration(
                    labelText: 'Reason for Blacklisting',
                    prefixIcon: Icon(Icons.report_problem_outlined),
                  ),
                ),
              ],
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
                final repo = ref.read(analyticsRepositoryProvider);
                await repo.addBlacklist(
                  phone: phoneCtrl.text.trim(),
                  reason: reasonCtrl.text.trim(),
                );
                ref.invalidate(blacklistProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Blacklist'),
            ),
          ],
        );
      },
    );
  }
}
