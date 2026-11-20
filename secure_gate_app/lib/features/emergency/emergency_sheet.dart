import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/notifications/alerts_manager.dart';
import '../../core/notifications/notification_service.dart';
import '../../core/theme/tokens.dart';
import '../../data/repositories/providers.dart';

void showEmergencySheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => const _EmergencySheetContent(),
  );
}

class _EmergencySheetContent extends ConsumerStatefulWidget {
  const _EmergencySheetContent();

  @override
  ConsumerState<_EmergencySheetContent> createState() =>
      _EmergencySheetContentState();
}

class _EmergencySheetContentState
    extends ConsumerState<_EmergencySheetContent> {
  String _selectedType = 'security';
  final _descController = TextEditingController();
  bool _isSending = false;

  final List<Map<String, dynamic>> _types = [
    {
      'type': 'security',
      'label': 'Security Threat',
      'icon': Icons.shield_outlined,
    },
    {
      'type': 'fire',
      'label': 'Fire Hazard',
      'icon': Icons.local_fire_department_outlined,
    },
    {
      'type': 'medical',
      'label': 'Medical Emergency',
      'icon': Icons.medical_services_outlined,
    },
    {
      'type': 'gas_leak',
      'label': 'Gas Leak',
      'icon': Icons.propane_tank_outlined,
    },
    {
      'type': 'electrical',
      'label': 'Electrical Hazard',
      'icon': Icons.bolt_outlined,
    },
    {
      'type': 'other',
      'label': 'Other',
      'icon': Icons.warning_amber_rounded,
    },
  ];

  Future<void> _sendEmergency() async {
    setState(() => _isSending = true);
    try {
      final user = ref.read(currentUserProvider).value;
      final repo = ref.read(analyticsRepositoryProvider);
      await repo.sendEmergency(
        type: _selectedType,
        description: _descController.text.trim(),
        triggeredName: user?.name,
        triggeredFlat: user?.flat,
      );
      // Immediately refresh alerts manager and pop up local push notification
      await ref.read(alertsManagerProvider.notifier).fetchAlerts(showNotification: false);
      try {
        final typeLabel = _selectedType.toUpperCase().replaceAll('_', ' ');
        await NotificationService().showNotification(
          id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          title: '🚨 SOS ALERT: $typeLabel',
          body: _descController.text.trim().isNotEmpty
              ? _descController.text.trim()
              : 'Emergency SOS broadcasted successfully.',
        );
      } catch (_) {}
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🚨 SOS Alert broadcasted across society!'),
            backgroundColor: AppColors.error,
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
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.warning_rounded,
                          color: AppColors.error, size: 24),
                      SizedBox(width: 8),
                      Text(
                        'Trigger Society SOS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          fontFamily: 'Poppins',
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Broadcasts an immediate high-priority alert to guards and residents.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textDarkSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Emergency Types
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _types.map((t) {
                  final isSelected = _selectedType == t['type'];
                  return ChoiceChip(
                    avatar: Icon(
                      t['icon'] as IconData,
                      size: 16,
                      color: isSelected ? Colors.white : AppColors.error,
                    ),
                    label: Text(t['label'] as String),
                    selected: isSelected,
                    selectedColor: AppColors.error,
                    onSelected: (_) =>
                        setState(() => _selectedType = t['type'] as String),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: _descController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Brief Description (Optional)',
                  hintText: 'e.g., Water leakage in A-wing lift lobby',
                ),
              ),
              const SizedBox(height: 20),

              ElevatedButton.icon(
                onPressed: _isSending ? null : _sendEmergency,
                icon: const Icon(Icons.send_rounded),
                label: _isSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Broadcast Emergency Alert'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: () async {
                  final url = Uri.parse('tel:112');
                  if (await canLaunchUrl(url)) {
                    await launchUrl(url);
                  }
                },
                icon: const Icon(Icons.call_rounded, color: AppColors.error),
                label: const Text(
                  'Call Police & Emergency 112',
                  style: TextStyle(color: AppColors.error),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.error),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
