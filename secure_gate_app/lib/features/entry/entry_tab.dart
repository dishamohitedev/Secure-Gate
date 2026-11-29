import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/walkin_request.dart';
import '../../data/models/pre_registration.dart';
import '../../data/models/vendor.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../vendors/vendors_tab.dart' show vendorsListProvider;

final entryQueueProvider =
    FutureProvider.autoDispose<List<WalkinRequest>>((ref) async {
  final repo = ref.watch(visitorRepositoryProvider);
  return repo.getWalkinQueue();
});

class EntryTab extends ConsumerStatefulWidget {
  const EntryTab({super.key});

  @override
  ConsumerState<EntryTab> createState() => _EntryTabState();
}

class _EntryTabState extends ConsumerState<EntryTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Walk-in form controllers
  final _walkinFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _flatController = TextEditingController();
  final _purposeController = TextEditingController();
  bool _isSubmittingWalkin = false;

  // Vendor entry form controllers
  final _vendorFormKey = GlobalKey<FormState>();
  final _vendorIdController = TextEditingController();
  final _vendorFlatController = TextEditingController();
  final _vendorPurposeController = TextEditingController();
  Vendor? _matchedVendor;
  bool _isSubmittingVendor = false;

  // OTP verify controllers
  final _otpFormKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  bool _isVerifyingOtp = false;
  PreRegistration? _verifiedPreReg;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _flatController.dispose();
    _purposeController.dispose();
    _otpController.dispose();
    _vendorIdController.dispose();
    _vendorFlatController.dispose();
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

  Future<void> _submitVendorWalkin() async {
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
      final repo = ref.read(visitorRepositoryProvider);
      final vendor = _matchedVendor!;
      final flat = _vendorFlatController.text.trim();
      final purpose = _vendorPurposeController.text.trim().isEmpty
          ? 'Service: ${vendor.category} (${vendor.badge})'
          : _vendorPurposeController.text.trim();

      await repo.addWalkinRequest(
        name: '[Vendor] ${vendor.name} (${vendor.badge})',
        phone: vendor.phone,
        flat: flat,
        purpose: purpose,
      );

      _vendorIdController.clear();
      _vendorFlatController.clear();
      _vendorPurposeController.clear();
      setState(() => _matchedVendor = null);

      ref.invalidate(entryQueueProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Entry request sent for ${vendor.name} to Flat $flat!'),
            backgroundColor: AppColors.success,
          ),
        );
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

  Future<void> _submitWalkin() async {
    if (!_walkinFormKey.currentState!.validate()) return;
    setState(() => _isSubmittingWalkin = true);

    try {
      final repo = ref.read(visitorRepositoryProvider);
      await repo.addWalkinRequest(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        flat: _flatController.text.trim(),
        purpose: _purposeController.text.trim(),
      );

      _nameController.clear();
      _phoneController.clear();
      _flatController.clear();
      _purposeController.clear();

      ref.invalidate(entryQueueProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Walk-in request sent to resident for approval!'),
            backgroundColor: AppColors.success,
          ),
        );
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
      if (mounted) setState(() => _isSubmittingWalkin = false);
    }
  }

  Future<void> _verifyOtp([String? code]) async {
    final otpToVerify = code ?? _otpController.text.trim();
    if (otpToVerify.isEmpty) return;
    setState(() {
      _isVerifyingOtp = true;
      _verifiedPreReg = null;
    });

    try {
      final repo = ref.read(preRegRepositoryProvider);
      final pre = await repo.verifyOtp(otpToVerify);
      if (mounted) {
        setState(() => _verifiedPreReg = pre);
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
      if (mounted) setState(() => _isVerifyingOtp = false);
    }
  }

  Future<void> _grantPreRegEntry() async {
    if (_verifiedPreReg == null) return;
    try {
      final repo = ref.read(visitorRepositoryProvider);
      await repo.addVisitor(
        name: _verifiedPreReg!.name,
        phone: _verifiedPreReg!.phone,
        flat: _verifiedPreReg!.flat,
        purpose: _verifiedPreReg!.purpose,
        preRegId: _verifiedPreReg!.id,
      );

      setState(() {
        _verifiedPreReg = null;
        _otpController.clear();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pre-registered visitor granted entry!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            labelPadding: const EdgeInsets.symmetric(horizontal: 14),
            indicatorColor: AppColors.guardPrimary,
            labelColor: AppColors.guardPrimary,
            unselectedLabelColor: AppColors.textDarkSecondary,
            tabs: const [
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.person_add_alt_1_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Visitor Walk-In'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.badge_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Vendor Entry (by ID)'),
                  ],
                ),
              ),
              Tab(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.qr_code_scanner_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Verify Pass / QR'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Visitor Walk-in
          _buildWalkinTab(),
          // Tab 2: Vendor Entry (by Vendor ID)
          _buildVendorEntryTab(),
          // Tab 3: Verify pre-registration OTP
          _buildVerifyOtpTab(),
        ],
      ),
    );
  }

  Widget _buildWalkinTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Walk-in form
          GlassCard(
            child: Form(
              key: _walkinFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Log Walk-In Visitor',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _nameController,
                    validator: (v) => Validators.required(v, 'Visitor Name'),
                    decoration: const InputDecoration(
                      labelText: 'Visitor Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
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
                        child: TextFormField(
                          controller: _flatController,
                          validator: (v) =>
                              Validators.required(v, 'Target Flat'),
                          decoration: const InputDecoration(
                            labelText: 'Flat (e.g. A-101)',
                            prefixIcon: Icon(Icons.door_front_door_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _purposeController,
                          validator: (v) => Validators.required(v, 'Purpose'),
                          decoration: const InputDecoration(
                            labelText: 'Purpose',
                            prefixIcon: Icon(Icons.info_outline),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _isSubmittingWalkin ? null : _submitWalkin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.guardPrimary,
                      foregroundColor: Colors.white,
                    ),
                    child: _isSubmittingWalkin
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Send Approval Request to Resident'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Walk-in Queue
          SectionHeader(
            title: 'Approval Queue',
            actionLabel: 'Refresh',
            onAction: () => ref.invalidate(entryQueueProvider),
          ),
          _buildQueueWidget(),
        ],
      ),
    );
  }

  Widget _buildVendorEntryTab() {
    final vendorsAsync = ref.watch(vendorsListProvider);
    final allVendors = vendorsAsync.value ?? [];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GlassCard(
            borderColor: AppColors.guardPrimary.withValues(alpha: 0.4),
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
                          color: AppColors.guardPrimary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.badge_outlined,
                          color: AppColors.guardPrimary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Log Vendor Walk-In',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            Text(
                              'Insert Vendor ID to auto-load credentials',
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

                  // Quick picker dropdown
                  if (allVendors.isNotEmpty) ...[
                    DropdownButtonFormField<Vendor>(
                      key: ValueKey(_matchedVendor?.id),
                      initialValue: _matchedVendor,
                      decoration: const InputDecoration(
                        labelText: 'Select Registered Vendor',
                        prefixIcon: Icon(Icons.people_outline),
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      isExpanded: true,
                      hint: const Text('Choose from registered vendors',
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

                  // Vendor ID text field
                  TextFormField(
                    controller: _vendorIdController,
                    validator: (v) {
                      if (_matchedVendor == null &&
                          (v == null || v.trim().isEmpty)) {
                        return 'Vendor ID / Badge is required';
                      }
                      return null;
                    },
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: 'Vendor ID / Badge (e.g. VND-001)',
                      hintText: 'Enter badge e.g. VND-001',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.search),
                        onPressed: () => _lookupVendor(
                            _vendorIdController.text, allVendors),
                        tooltip: 'Lookup Vendor ID',
                      ),
                    ),
                    onChanged: (val) => _lookupVendor(val, allVendors),
                  ),

                  // Matched vendor details preview card
                  if (_matchedVendor != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.guardPrimary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                        border: Border.all(
                            color: AppColors.guardPrimary
                                .withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor:
                                AppColors.guardPrimary.withValues(alpha: 0.2),
                            child: const Icon(Icons.storefront_rounded,
                                color: AppColors.guardPrimary, size: 20),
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
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14),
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
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(Icons.check_circle,
                                                size: 10,
                                                color: AppColors.success),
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
                                  '${_matchedVendor!.category} • Badge: ${_matchedVendor!.badge} • 📞 ${_matchedVendor!.phone}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textDarkSecondary),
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
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600),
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
                        child: TextFormField(
                          controller: _vendorFlatController,
                          validator: (v) =>
                              Validators.required(v, 'Target Flat'),
                          decoration: const InputDecoration(
                            labelText: 'Destination Flat (e.g. A-101)',
                            prefixIcon: Icon(Icons.door_front_door_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _vendorPurposeController,
                          decoration: const InputDecoration(
                            labelText: 'Service Purpose',
                            prefixIcon: Icon(Icons.build_outlined),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed:
                        _isSubmittingVendor ? null : _submitVendorWalkin,
                    icon: const Icon(Icons.send_rounded),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.guardPrimary,
                      foregroundColor: Colors.white,
                    ),
                    label: _isSubmittingVendor
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Send Vendor Approval Request'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Walk-in Queue below
          SectionHeader(
            title: 'Approval Queue',
            actionLabel: 'Refresh',
            onAction: () => ref.invalidate(entryQueueProvider),
          ),
          _buildQueueWidget(),
        ],
      ),
    );
  }

  Widget _buildQueueWidget() {
    final queueAsync = ref.watch(entryQueueProvider);

    return queueAsync.when(
      data: (queue) {
        if (queue.isEmpty) {
          return const GlassCard(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: Text(
                  'No active walk-in requests.',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textDarkSecondary,
                  ),
                ),
              ),
            ),
          );
        }

        return Column(
          children: queue.map((req) {
            return GlassCard(
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          '${req.name} (${req.flat})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusBadge(status: req.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${req.phone} • ${req.purpose} • ${Formatters.relativeTime(req.time)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textDarkSecondary,
                    ),
                  ),
                  if (req.isApproved) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final repo = ref.read(visitorRepositoryProvider);
                          await repo.grantWalkinEntry(req.id);
                          ref.invalidate(entryQueueProvider);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Gate entry granted for ${req.name}!'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Grant Gate Entry'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.success,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error loading queue: $e'),
    );
  }

  Widget _buildVerifyOtpTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // QR Scanner launch card
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderColor: AppColors.guardPrimary.withValues(alpha: 0.5),
            child: Column(
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 48,
                  color: AppColors.guardPrimary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Scan Guest QR Pass',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Poppins',
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Quickly verify visitor by scanning their pass QR',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textDarkSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () async {
                    final scannedOtp =
                        await context.push<String>('/qr-scan');
                    if (scannedOtp != null && scannedOtp.isNotEmpty) {
                      _otpController.text = scannedOtp;
                      _verifyOtp(scannedOtp);
                    }
                  },
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Open QR Scanner'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.guardPrimary,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Manual 6-digit OTP verification form
          GlassCard(
            child: Form(
              key: _otpFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Or Enter 6-Digit Pass Code',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    validator: Validators.otp,
                    decoration: const InputDecoration(
                      labelText: '6-digit OTP',
                      prefixIcon: Icon(Icons.pin_outlined),
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: _isVerifyingOtp ? null : () => _verifyOtp(),
                    child: _isVerifyingOtp
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Verify Pass Code'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Verified visitor info card
          if (_verifiedPreReg != null) ...[
            GlassCard(
              borderColor: AppColors.success,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle,
                          color: AppColors.success, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Pass Validated Successfully',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  Text(
                    'Visitor: ${_verifiedPreReg!.name}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text('Phone: ${_verifiedPreReg!.phone}'),
                  Text('Visiting Flat: ${_verifiedPreReg!.flat}'),
                  Text('Purpose: ${_verifiedPreReg!.purpose}'),
                  Text(
                      'Expected Time: ${_verifiedPreReg!.date} ${_verifiedPreReg!.time}'),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _grantPreRegEntry,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Grant Gate Entry Now'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
