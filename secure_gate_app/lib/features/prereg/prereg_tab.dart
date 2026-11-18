import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/models/pre_registration.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/status_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/empty_state.dart';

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

class _PreRegTabState extends ConsumerState<PreRegTab> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _purposeController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _purposeController.dispose();
    super.dispose();
  }

  Future<void> _submitPreRegistration() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(currentUserProvider).value;
      final repo = ref.read(preRegRepositoryProvider);

      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final hour = _selectedTime.hour.toString().padLeft(2, '0');
      final minute = _selectedTime.minute.toString().padLeft(2, '0');
      final timeStr = '$hour:$minute';

      final res = await repo.createPreRegistration(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        flat: user?.flat ?? '',
        date: dateStr,
        time: timeStr,
        purpose: _purposeController.text.trim(),
      );

      final entry = res['entry'] as PreRegistration;

      _nameController.clear();
      _phoneController.clear();
      _purposeController.clear();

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
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final preRegListAsync = ref.watch(residentPreRegListProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Pre-registration Form
          GlassCard(
            borderColor: AppColors.residentPrimary.withValues(alpha: 0.4),
            child: Form(
              key: _formKey,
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
                  const SizedBox(height: 6),
                  const Text(
                    'Create an instant gate pass with QR code for your guest',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textDarkSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    validator: (v) => Validators.required(v, 'Guest Name'),
                    decoration: const InputDecoration(
                      labelText: 'Guest Full Name',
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
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now()
                                  .add(const Duration(days: 30)),
                            );
                            if (picked != null) {
                              setState(() => _selectedDate = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_outlined,
                              size: 16),
                          label: Text(
                            DateFormat('dd MMM').format(_selectedDate),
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
                              initialTime: _selectedTime,
                            );
                            if (picked != null) {
                              setState(() => _selectedTime = picked);
                            }
                          },
                          icon: const Icon(Icons.access_time_rounded, size: 16),
                          label: Text(
                            _selectedTime.format(context),
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _purposeController,
                    validator: (v) => Validators.required(v, 'Purpose'),
                    decoration: const InputDecoration(
                      labelText: 'Purpose (e.g. Dinner, Repair)',
                      prefixIcon: Icon(Icons.bookmark_outline),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed:
                        _isSubmitting ? null : _submitPreRegistration,
                    icon: const Icon(Icons.qr_code_rounded),
                    label: _isSubmitting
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
                      backgroundColor: AppColors.residentPrimary,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Previous Passes
          SectionHeader(
            title: 'My Guest Passes',
            actionLabel: 'Refresh',
            onAction: () => ref.invalidate(residentPreRegListProvider),
          ),
          preRegListAsync.when(
            data: (passes) {
              if (passes.isEmpty) {
                return const EmptyState(
                  icon: Icons.confirmation_number_outlined,
                  title: 'No Guest Passes',
                  message: 'You have not pre-registered any visitors yet.',
                );
              }
              return Column(
                children: passes.map((p) {
                  return GlassCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    onTap: () => context.push('/pass', extra: p),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${p.date} at ${p.time} • ${p.purpose}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textDarkSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'OTP: ${p.otp}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppColors.residentPrimary,
                              ),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            StatusBadge(status: p.status),
                            const SizedBox(height: 8),
                            const Icon(
                              Icons.qr_code_rounded,
                              size: 20,
                              color: AppColors.residentPrimary,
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
}
