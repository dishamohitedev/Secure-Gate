import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/vendor.dart';
import '../../data/models/pre_registration.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/empty_state.dart';
import '../logbook/logbook_tab.dart' show logbookVisitorsProvider;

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
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddVendorDialog(context, ref),
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.person_add_rounded, color: Colors.white),
        label: const Text('Add Vendor',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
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
                // Category Chips with Add Vendor Action
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      ActionChip(
                        avatar: const Icon(Icons.add_rounded,
                            size: 16, color: Colors.white),
                        label: const Text('Add Vendor'),
                        backgroundColor: AppColors.primary,
                        labelStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        onPressed: () => _showAddVendorDialog(context, ref),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadii.pill),
                          side: const BorderSide(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ...categories.map((cat) {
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
                              color: selected
                                  ? Colors.white
                                  : AppColors.textDarkSecondary,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppRadii.pill),
                              side: BorderSide(
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.darkBorder,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // Vendor List
                Expanded(
                  child: filtered.isEmpty
                      ? EmptyState(
                          icon: Icons.storefront_outlined,
                          title: 'No Vendors Found',
                          message: 'No vendors match this category filter.',
                          actionLabel: 'Add Vendor',
                          onAction: () => _showAddVendorDialog(context, ref),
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
                  const SizedBox(height: 10),

                  // Pre-Register / Book Visit Pass (Residents)
                  if (user?.isResident == true) ...[
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showPreRegisterVendorDialog(context, ref, v);
                      },
                      icon: const Icon(Icons.confirmation_number_outlined),
                      label: const Text('Pre-Register / Book Visit Pass'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.residentPrimary,
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Rate Vendor Button (Residents with completed duty & Admin only; Guards cannot vote)
                  Builder(
                    builder: (context) {
                      // Guards cannot vote
                      if (user?.isGuard == true) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.darkCard,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            border: Border.all(color: AppColors.darkBorder),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.shield_outlined,
                                  size: 16, color: AppColors.textDarkSecondary),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Guard access: Voting is for residents & admin',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDarkSecondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }

                      final visitors =
                          ref.read(logbookVisitorsProvider).value ?? [];
                      final canRate = user?.isAdmin == true ||
                          (user?.isResident == true &&
                              visitors.any((vis) =>
                                  (vis.phone == v.phone ||
                                      vis.name.toLowerCase() ==
                                          v.name.toLowerCase()) &&
                                  vis.hasLeftFlat));

                      if (canRate) {
                        return OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _showRateVendorDialog(context, ref, v.id);
                          },
                          icon: const Icon(Icons.star_rate_rounded,
                              color: AppColors.warning),
                          label: const Text('Add Review & Rating'),
                        );
                      } else {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                            border: Border.all(
                                color:
                                    AppColors.warning.withValues(alpha: 0.3)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.lock_clock_rounded,
                                  color: AppColors.warning, size: 20),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Ratings can only be given after this person visits your home and leaves after performing duty.',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDarkSecondary),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                    },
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

  void _showPreRegisterVendorDialog(
      BuildContext context, WidgetRef ref, Vendor v) {
    DateTime selectedDate = DateTime.now();
    TimeOfDay selectedTime = TimeOfDay.now();
    final purposeCtrl = TextEditingController(text: 'Service: ${v.category}');
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.residentPrimary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.badge_outlined,
                                color: AppColors.residentPrimary, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pre-Register ${v.name}',
                                  style: const TextStyle(
                                      fontSize: 17, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '${v.category} • Badge: ${v.badge}',
                                  style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDarkSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Expected Date & Time:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showDatePicker(
                                  context: context,
                                  initialDate: selectedDate,
                                  firstDate: DateTime.now(),
                                  lastDate: DateTime.now()
                                      .add(const Duration(days: 30)),
                                );
                                if (picked != null) {
                                  setModalState(() => selectedDate = picked);
                                }
                              },
                              icon: const Icon(Icons.calendar_today_outlined,
                                  size: 16),
                              label: Text(
                                DateFormat('dd MMM').format(selectedDate),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () async {
                                final picked = await showTimePicker(
                                  context: context,
                                  initialTime: selectedTime,
                                );
                                if (picked != null) {
                                  setModalState(() => selectedTime = picked);
                                }
                              },
                              icon: const Icon(Icons.access_time_rounded,
                                  size: 16),
                              label: Text(
                                selectedTime.format(context),
                                style: const TextStyle(fontSize: 12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: purposeCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Service Notes / Job Description',
                          prefixIcon: Icon(Icons.build_outlined),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: isSubmitting
                            ? null
                            : () async {
                                setModalState(() => isSubmitting = true);
                                try {
                                  final user =
                                      ref.read(currentUserProvider).value;
                                  final repo =
                                      ref.read(preRegRepositoryProvider);
                                  final dateStr = DateFormat('yyyy-MM-dd')
                                      .format(selectedDate);
                                  final hour = selectedTime.hour
                                      .toString()
                                      .padLeft(2, '0');
                                  final min = selectedTime.minute
                                      .toString()
                                      .padLeft(2, '0');
                                  final res =
                                      await repo.createPreRegistration(
                                    name: '[Vendor] ${v.name} (${v.badge})',
                                    phone: v.phone,
                                    flat: user?.flat ?? '',
                                    date: dateStr,
                                    time: '$hour:$min',
                                    purpose: purposeCtrl.text.trim().isEmpty
                                        ? 'Service: ${v.category}'
                                        : purposeCtrl.text.trim(),
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  final entry =
                                      res['entry'] as PreRegistration;
                                  if (context.mounted) {
                                    context.push('/pass', extra: entry);
                                  }
                                } catch (e) {
                                  setModalState(() => isSubmitting = false);
                                  if (ctx.mounted) {
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                          content: Text('Failed: $e'),
                                          backgroundColor: AppColors.error),
                                    );
                                  }
                                }
                              },
                        icon: const Icon(Icons.qr_code_rounded),
                        label: isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Generate Vendor Pass & QR Code'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.residentPrimary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showRateVendorDialog(
      BuildContext context, WidgetRef ref, String vendorId) {
    final user = ref.read(currentUserProvider).value;
    if (user?.isGuard == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Guards cannot vote. Voting is reserved for residents and admin.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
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
                    try {
                      await repo.rateVendor(
                        id: vendorId,
                        stars: stars,
                        comment: commentCtrl.text.trim(),
                      );
                      ref.invalidate(vendorsListProvider);
                      if (ctx.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Thank you! Review submitted.'),
                            backgroundColor: AppColors.success,
                          ),
                        );
                      }
                    } catch (e) {
                      if (ctx.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to submit review: $e'),
                            backgroundColor: AppColors.error,
                          ),
                        );
                      }
                    }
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
