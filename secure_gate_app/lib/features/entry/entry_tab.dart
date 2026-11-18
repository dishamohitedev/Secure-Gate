import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/walkin_request.dart';
import '../../data/models/pre_registration.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/otp_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';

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

  // OTP verify controllers
  final _otpFormKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();
  bool _isVerifyingOtp = false;
  PreRegistration? _verifiedPreReg;

  // Generated OTP from entry grant
  String? _grantedOtp;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _flatController.dispose();
    _purposeController.dispose();
    _otpController.dispose();
    super.dispose();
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
      final res = await repo.addVisitor(
        name: _verifiedPreReg!.name,
        phone: _verifiedPreReg!.phone,
        flat: _verifiedPreReg!.flat,
        purpose: _verifiedPreReg!.purpose,
        preRegId: _verifiedPreReg!.id,
      );

      setState(() {
        _grantedOtp = res['otp']?.toString();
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
            indicatorColor: AppColors.guardPrimary,
            labelColor: AppColors.guardPrimary,
            unselectedLabelColor: AppColors.textDarkSecondary,
            tabs: const [
              Tab(text: 'Walk-In Request'),
              Tab(text: 'Verify OTP / QR'),
            ],
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Walk-in form + walkin approval queue
          _buildWalkinTab(),
          // Tab 2: Verify pre-registration OTP
          _buildVerifyOtpTab(),
        ],
      ),
    );
  }

  Widget _buildWalkinTab() {
    final queueAsync = ref.watch(entryQueueProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_grantedOtp != null) ...[
            OtpCard(otp: _grantedOtp!, label: 'VISITOR ENTERED GATE PASS'),
            const SizedBox(height: 16),
          ],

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
          queueAsync.when(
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
                            Text(
                              '${req.name} (${req.flat})',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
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
                                final repo =
                                    ref.read(visitorRepositoryProvider);
                                final res =
                                    await repo.grantWalkinEntry(req.id);
                                setState(() {
                                  _grantedOtp = res['otp']?.toString();
                                });
                                ref.invalidate(entryQueueProvider);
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
          ),
        ],
      ),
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
