import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/vendor.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/empty_state.dart';

final vendorsListProvider =
    FutureProvider.autoDispose<List<Vendor>>((ref) async {
  final repo = ref.watch(vendorRepositoryProvider);
  return repo.getVendors();
});

class SelectedVendorCategoryNotifier extends Notifier<String> {
  @override
  String build() => 'All';
  void set(String val) => state = val;
}

final selectedVendorCategoryProvider =
    NotifierProvider<SelectedVendorCategoryNotifier, String>(
        SelectedVendorCategoryNotifier.new);

class VendorsTab extends ConsumerWidget {
  const VendorsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorsAsync = ref.watch(vendorsListProvider);
    final selectedCategory = ref.watch(selectedVendorCategoryProvider);
    final user = ref.watch(currentUserProvider).value;
    final prefs = ref.watch(prefsProvider);
    final favs = prefs.favoriteVendors;

    return Scaffold(
      floatingActionButton: (user?.isGuard == true || user?.isAdmin == true)
          ? FloatingActionButton(
              onPressed: () => _showAddVendorDialog(context, ref),
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.add_rounded, color: Colors.white),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(vendorsListProvider),
        child: vendorsAsync.when(
          data: (vendors) {
            final categories = [
              'All',
              'Favorites',
              ...{for (final v in vendors) v.category}
            ];

            var filtered = vendors;
            if (selectedCategory == 'Favorites') {
              filtered = vendors.where((v) => favs.contains(v.id)).toList();
            } else if (selectedCategory != 'All') {
              filtered =
                  vendors.where((v) => v.category == selectedCategory).toList();
            }

            return Column(
              children: [
                // Category Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: categories.map((cat) {
                      final selected = selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: selected,
                          onSelected: (_) => ref
                              .read(selectedVendorCategoryProvider.notifier)
                              .set(cat),
                          selectedColor: AppColors.primary,
                          labelStyle: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            color:
                                selected ? Colors.white : AppColors.textDarkSecondary,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadii.pill),
                            side: BorderSide(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.darkBorder,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // Vendor List
                Expanded(
                  child: filtered.isEmpty
                      ? const EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'No Vendors Found',
                          message: 'No vendors match this category filter.',
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final v = filtered[index];
                            final isFav = favs.contains(v.id);

                            return GlassCard(
                              margin: const EdgeInsets.only(bottom: 12),
                              onTap: () =>
                                  _showVendorDetails(context, ref, v, user),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          children: [
                                            Text(
                                              v.name,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            if (v.verified) ...[
                                              const SizedBox(width: 6),
                                              const Icon(
                                                Icons.verified_rounded,
                                                size: 18,
                                                color: AppColors.primary,
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        icon: Icon(
                                          isFav
                                              ? Icons.star_rounded
                                              : Icons.star_outline_rounded,
                                          color: isFav
                                              ? AppColors.warning
                                              : AppColors.textDarkSecondary,
                                        ),
                                        onPressed: () async {
                                          await prefs
                                              .toggleFavoriteVendor(v.id);
                                          ref.invalidate(vendorsListProvider);
                                        },
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${v.category} • ${v.badge}',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textDarkSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              size: 18,
                                              color: AppColors.warning),
                                          const SizedBox(width: 4),
                                          Text(
                                            v.ratings.isNotEmpty
                                                ? v.averageRating
                                                    .toStringAsFixed(1)
                                                : 'New',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                          Text(
                                            ' (${v.ratings.length} reviews)',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color:
                                                  AppColors.textDarkSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '${v.visits} visits',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textDarkSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }

  void _showVendorDetails(
      BuildContext context, WidgetRef ref, Vendor v, dynamic user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          v.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (v.verified)
                        const Chip(
                          label: Text(
                            'VERIFIED',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${v.category} • Badge: ${v.badge}'),
                  const SizedBox(height: 16),

                  // Call vendor
                  ElevatedButton.icon(
                    onPressed: () async {
                      final url = Uri.parse('tel:${v.phone}');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    icon: const Icon(Icons.call_rounded),
                    label: Text('Call ${v.phone}'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.guardPrimary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Rate Vendor Button
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showRateVendorDialog(context, ref, v.id);
                    },
                    icon: const Icon(Icons.star_rate_rounded),
                    label: const Text('Add Review & Rating'),
                  ),

                  // Admin Toggle Verify
                  if (user?.isAdmin == true) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () async {
                        final repo = ref.read(vendorRepositoryProvider);
                        await repo.verifyVendor(v.id, !v.verified);
                        ref.invalidate(vendorsListProvider);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(v.verified
                          ? 'Revoke Verified Badge'
                          : 'Grant Verified Badge'),
                    ),
                  ],
                  const Divider(height: 24),

                  const Text(
                    'Resident Reviews',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  if (v.reviews.isEmpty)
                    const Text(
                      'No written reviews yet. Be the first to review!',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.textDarkSecondary),
                    )
                  else
                    ...v.reviews.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.darkCard,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: List.generate(
                                  5,
                                  (idx) => Icon(
                                    idx < r.stars
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    size: 16,
                                    color: AppColors.warning,
                                  ),
                                ),
                              ),
                              if (r.comment.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(r.comment,
                                    style: const TextStyle(fontSize: 13)),
                              ],
                            ],
                          ),
                        )),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showRateVendorDialog(
      BuildContext context, WidgetRef ref, String vendorId) {
    int stars = 5;
    final commentCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Rate Vendor'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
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
                          size: 32,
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
                      hintText: 'Share your service experience...',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final repo = ref.read(vendorRepositoryProvider);
                    await repo.rateVendor(
                      id: vendorId,
                      stars: stars,
                      comment: commentCtrl.text.trim(),
                    );
                    ref.invalidate(vendorsListProvider);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Submit Review'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showAddVendorDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final catCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Register Vendor'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  validator: (v) => Validators.required(v, 'Vendor Name'),
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: phoneCtrl,
                  validator: Validators.phone,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: catCtrl,
                  validator: (v) => Validators.required(v, 'Category'),
                  decoration: const InputDecoration(
                      labelText: 'Category (e.g. Electrician)'),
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
                final repo = ref.read(vendorRepositoryProvider);
                await repo.addVendor(
                  name: nameCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  category: catCtrl.text.trim(),
                );
                ref.invalidate(vendorsListProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Add Vendor'),
            ),
          ],
        );
      },
    );
  }
}
