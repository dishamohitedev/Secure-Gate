import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/pre_registration.dart';
import '../../data/models/vendor.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/empty_state.dart';
import '../vendors/vendors_tab.dart' show vendorsListProvider;

final residentPreRegListProvider =
    FutureProvider.autoDispose<List<PreRegistration>>((ref) async {
  final repo = ref.watch(preRegRepositoryProvider);
  return repo.getPreRegistrations();
});

class PreRegTab extends ConsumerStatefulWidget {
  const PreRegTab({super.key});

  @override
  ConsumerState<PreRegTab> createState() => _PreRegTabState();
}

class _PreRegTabState extends ConsumerState<PreRegTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Visitor Pass form controllers
  final _visitorFormKey = GlobalKey<FormState>();
  final _visitorNameController = TextEditingController();
  final _visitorPhoneController = TextEditingController();
  final _visitorPurposeController = TextEditingController();
  DateTime _visitorDate = DateTime.now();
  TimeOfDay _visitorTime = TimeOfDay.now();
  bool _isSubmittingVisitor = false;

  // Vendor Pass form controllers
  final _vendorFormKey = GlobalKey<FormState>();
  final _vendorIdController = TextEditingController();
  final _vendorPurposeController = TextEditingController();
  Vendor? _matchedVendor;
  DateTime _vendorDate = DateTime.now();
  TimeOfDay _vendorTime = TimeOfDay.now();
  bool _isSubmittingVendor = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _visitorNameController.dispose();
    _visitorPhoneController.dispose();
    _visitorPurposeController.dispose();
    _vendorIdController.dispose();
    _vendorPurposeController.dispose();
    super.dispose();
  }

  void _lookupVendor(String query, List<Vendor> allVendors) {
    final clean = query.trim().toUpperCase();
    if (clean.isEmpty) {
      setState(() => _matchedVendor = null);
      return;
    }
    final match = allVendors.where((v) {
      return v.badge.toUpperCase() == clean ||
          v.id.toUpperCase() == clean ||
          v.phone == query.trim() ||
          v.name.toUpperCase() == clean ||
          v.badge.toUpperCase().contains(clean) ||
          v.name.toUpperCase().contains(clean);
    }).firstOrNull;

    setState(() {
      _matchedVendor = match;
      if (match != null && _vendorPurposeController.text.isEmpty) {
        _vendorPurposeController.text = 'Service: ${match.category}';
      }
    });
  }

  Future<void> _submitVisitorPreRegistration() async {
    if (!_visitorFormKey.currentState!.validate()) return;
    setState(() => _isSubmittingVisitor = true);

    try {
      final user = ref.read(currentUserProvider).value;
      final repo = ref.read(preRegRepositoryProvider);

      final dateStr = DateFormat('yyyy-MM-dd').format(_visitorDate);
      final hour = _visitorTime.hour.toString().padLeft(2, '0');
      final minute = _visitorTime.minute.toString().padLeft(2, '0');
      final timeStr = '$hour:$minute';

      final res = await repo.createPreRegistration(
        name: _visitorNameController.text.trim(),
        phone: _visitorPhoneController.text.trim(),
        flat: user?.flat ?? '',
        date: dateStr,
        time: timeStr,
        purpose: _visitorPurposeController.text.trim(),
      );

      final entry = res['entry'] as PreRegistration;

      _visitorNameController.clear();
      _visitorPhoneController.clear();
      _visitorPurposeController.clear();

      ref.invalidate(residentPreRegListProvider);

      if (mounted) {
        context.push('/pass', extra: entry);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmittingVisitor = false);
    }
  }

  Future<void> _submitVendorPreRegistration() async {
    if (!_vendorFormKey.currentState!.validate()) return;
    if (_matchedVendor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select or enter a valid Vendor ID (e.g. VND-001)'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    setState(() => _isSubmittingVendor = true);

    try {
      final user = ref.read(currentUserProvider).value;
      final repo = ref.read(preRegRepositoryProvider);
      final vendor = _matchedVendor!;

      final dateStr = DateFormat('yyyy-MM-dd').format(_vendorDate);
      final hour = _vendorTime.hour.toString().padLeft(2, '0');
      final minute = _vendorTime.minute.toString().padLeft(2, '0');
      final timeStr = '$hour:$minute';

      final purpose = _vendorPurposeController.text.trim().isEmpty
          ? 'Service: ${vendor.category}'
          : _vendorPurposeController.text.trim();

      final res = await repo.createPreRegistration(
        name: '[Vendor] ${vendor.name} (${vendor.badge})',
        phone: vendor.phone,
        flat: user?.flat ?? '',
        date: dateStr,
        time: timeStr,
        purpose: purpose,
      );

      final entry = res['entry'] as PreRegistration;

      _vendorIdController.clear();
      _vendorPurposeController.clear();
      setState(() => _matchedVendor = null);

      ref.invalidate(residentPreRegListProvider);

      if (mounted) {
        context.push('/pass', extra: entry);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmittingVendor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preRegListAsync = ref.watch(residentPreRegListProvider);
    final vendorsAsync = ref.watch(vendorsListProvider);
    final allVendors = vendorsAsync.value ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Tab switcher for Visitor Pass vs Vendor Pass
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF102E28)
                  : const Color(0xFFE8FAF6),
              borderRadius: BorderRadius.circular(AppRadii.md),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : const Color(0xFF99E7DA),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(AppRadii.md - 4),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: isDark
                  ? AppColors.textDarkSecondary
                  : const Color(0xFF0F766E),
              labelStyle:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              tabs: const [
                Tab(
                  icon: Icon(Icons.person_outline, size: 18),
                  text: 'Visitor Pass',
                ),
                Tab(
                  icon: Icon(Icons.badge_outlined, size: 18),
                  text: 'Vendor Pass (by ID)',
                ),
              ],
              onTap: (index) => setState(() {}),
            ),
          ),

          // Tab Form content
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, _) {
              if (_tabController.index == 0) {
                return _buildVisitorForm();
              } else {
                return _buildVendorForm(allVendors);
              }
            },
          ),

          const SizedBox(height: 24),

          // Previous Passes
          SectionHeader(
            title: 'My Passes & Gate Codes',
            actionLabel: 'Refresh',
            onAction: () => ref.invalidate(residentPreRegListProvider),
          ),
          preRegListAsync.when(
            data: (passes) {
              if (passes.isEmpty) {
                return const EmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No Active Passes',
                  message: 'You have not pre-registered any visitors or vendors yet.',
                );
              }
              return Column(
                children: passes.map((p) {
                  final isVendor = p.name.contains('[Vendor]') ||
                      p.purpose.toLowerCase().contains('service') ||
                      p.purpose.toLowerCase().contains('vendor');
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => context.push('/pass', extra: p),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (isVendor) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      margin: const EdgeInsets.only(right: 6),
                                      decoration: BoxDecoration(
                                        color: AppColors.secondary
                                            .withValues(alpha: 0.2),
                                        borderRadius:
                                            BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'VENDOR',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.secondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                  Expanded(
                                    child: Text(
                                      isVendor
                                          ? p.name.replaceFirst('[Vendor] ', '').replaceFirst('[Vendor]', '').trim()
                                          : p.name,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${p.date} at ${p.time} • ${p.purpose}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textDarkSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Pass Code: ${p.otp}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusBadge(status: p.status),
                            const SizedBox(height: 8),
                            const Icon(
                              Icons.qr_code_rounded,
                              size: 22,
                              color: AppColors.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error loading passes: $e'),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitorForm() {
    return GlassCard(
      borderColor: AppColors.primary.withValues(alpha: 0.4),
      child: Form(
        key: _visitorFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Pre-Register Visitor',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Create an instant gate pass with QR code for your guest',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textDarkSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _visitorNameController,
              validator: (v) => Validators.required(v, 'Guest Name'),
              decoration: const InputDecoration(
                labelText: 'Guest Full Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _visitorPhoneController,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
              decoration: const InputDecoration(
                labelText: '10-digit Phone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _visitorDate,
                        firstDate: DateTime.now(),
                        lastDate:
                            DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        setState(() => _visitorDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(
                      DateFormat('dd MMM').format(_visitorDate),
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
                        initialTime: _visitorTime,
                      );
                      if (picked != null) {
                        setState(() => _visitorTime = picked);
                      }
                    },
                    icon: const Icon(Icons.access_time_rounded, size: 16),
                    label: Text(
                      _visitorTime.format(context),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _visitorPurposeController,
              validator: (v) => Validators.required(v, 'Purpose'),
              decoration: const InputDecoration(
                labelText: 'Purpose (e.g. Dinner, Family Visit)',
                prefixIcon: Icon(Icons.bookmark_outline),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed:
                  _isSubmittingVisitor ? null : _submitVisitorPreRegistration,
              icon: const Icon(Icons.qr_code_rounded),
              label: _isSubmittingVisitor
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Generate Pass & QR Code'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVendorForm(List<Vendor> allVendors) {
    return GlassCard(
      borderColor: AppColors.secondary.withValues(alpha: 0.4),
      child: Form(
        key: _vendorFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.badge_outlined,
                    color: AppColors.secondary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pre-Register Vendor',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      Text(
                        'Generate verified gate pass by inserting Vendor ID',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textDarkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Registered Vendors Dropdown
            if (allVendors.isNotEmpty) ...[
              DropdownButtonFormField<Vendor>(
                key: ValueKey(_matchedVendor?.id),
                initialValue: _matchedVendor,
                decoration: const InputDecoration(
                  labelText: 'Select Registered Vendor',
                  prefixIcon: Icon(Icons.storefront_outlined),
                  contentPadding:
                      EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                isExpanded: true,
                hint: const Text('Choose from society vendors',
                    style: TextStyle(fontSize: 13)),
                items: allVendors.map((v) {
                  return DropdownMenuItem<Vendor>(
                    value: v,
                    child: Text(
                      '${v.badge} • ${v.name} (${v.category})',
                      style: const TextStyle(fontSize: 13),
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (selected) {
                  if (selected != null) {
                    _vendorIdController.text = selected.badge;
                    setState(() {
                      _matchedVendor = selected;
                      if (_vendorPurposeController.text.isEmpty) {
                        _vendorPurposeController.text =
                            'Service: ${selected.category}';
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
            ],

            // Vendor ID Input Field
            TextFormField(
              controller: _vendorIdController,
              validator: (v) {
                if (_matchedVendor == null && (v == null || v.trim().isEmpty)) {
                  return 'Vendor ID / Badge is required';
                }
                return null;
              },
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Vendor ID / Badge (e.g. VND-001)',
                hintText: 'Enter Vendor ID e.g. VND-001',
                prefixIcon: const Icon(Icons.badge_outlined),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () =>
                      _lookupVendor(_vendorIdController.text, allVendors),
                  tooltip: 'Lookup Vendor ID',
                ),
              ),
              onChanged: (val) => _lookupVendor(val, allVendors),
            ),

            // Vendor card preview
            if (_matchedVendor != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                  border: Border.all(
                      color: AppColors.secondary.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor:
                          AppColors.secondary.withValues(alpha: 0.2),
                      child: const Icon(Icons.storefront_rounded,
                          color: AppColors.secondary, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _matchedVendor!.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700, fontSize: 14),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (_matchedVendor!.verified)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.success
                                        .withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.check_circle,
                                          size: 10, color: AppColors.success),
                                      SizedBox(width: 3),
                                      Text(
                                        'VERIFIED',
                                        style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.success),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${_matchedVendor!.category} • Badge: ${_matchedVendor!.badge} • Ph: ${_matchedVendor!.phone}',
                            style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textDarkSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  size: 14, color: AppColors.warning),
                              const SizedBox(width: 2),
                              Text(
                                '${_matchedVendor!.averageRating > 0 ? _matchedVendor!.averageRating.toStringAsFixed(1) : "New"} (${_matchedVendor!.reviews.length} reviews)',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${_matchedVendor!.visits} visits',
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textDarkSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _vendorDate,
                        firstDate: DateTime.now(),
                        lastDate:
                            DateTime.now().add(const Duration(days: 30)),
                      );
                      if (picked != null) {
                        setState(() => _vendorDate = picked);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(
                      DateFormat('dd MMM').format(_vendorDate),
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
                        initialTime: _vendorTime,
                      );
                      if (picked != null) {
                        setState(() => _vendorTime = picked);
                      }
                    },
                    icon: const Icon(Icons.access_time_rounded, size: 16),
                    label: Text(
                      _vendorTime.format(context),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _vendorPurposeController,
              decoration: const InputDecoration(
                labelText: 'Service Purpose / Job Details',
                prefixIcon: Icon(Icons.build_outlined),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed:
                  _isSubmittingVendor ? null : _submitVendorPreRegistration,
              icon: const Icon(Icons.qr_code_rounded),
              label: _isSubmittingVendor
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Generate Vendor Gate Pass & QR'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
