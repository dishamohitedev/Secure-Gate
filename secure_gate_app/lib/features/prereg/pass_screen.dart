import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/pre_registration.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/orb_background.dart';
import '../../shared/widgets/status_badge.dart';

class PassScreen extends StatelessWidget {
  final PreRegistration entry;

  const PassScreen({super.key, required this.entry});

  Future<void> _sharePass() async {
    final text = '🔐 Secure Gate Visitor Pass\n\n'
        'Hello ${entry.name},\n'
        'You have been pre-registered for Flat ${entry.flat}.\n\n'
        '📅 Date: ${entry.date}\n'
        '⏰ Expected Time: ${entry.time}\n'
        '🎯 Purpose: ${entry.purpose}\n\n'
        '🔑 6-Digit Gate Pass Code: ${entry.otp}\n\n'
        'Show this code or QR pass at the security gate for seamless entry.';

    try {
      await SharePlus.instance.share(ShareParams(
        text: text,
        subject: 'Secure Gate Pass for Flat ${entry.flat}',
      ));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Visitor Gate Pass'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_rounded),
            onPressed: _sharePass,
          ),
        ],
      ),
      body: OrbBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Pass Card
                GlassCard(
                  padding: const EdgeInsets.all(24),
                  borderColor: AppColors.primary.withValues(alpha: 0.5),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SECURE GATE PASS',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: AppColors.primary,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              Text(
                                'Residential Entry Token',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textDarkSecondary,
                                ),
                              ),
                            ],
                          ),
                          StatusBadge(status: entry.status),
                        ],
                      ),
                      const Divider(height: 32),

                      // QR Code
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadii.lg),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.1),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: QrImageView(
                          data: entry.otp,
                          version: QrVersions.auto,
                          size: 190,
                          backgroundColor: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Large OTP digits
                      const Text(
                        'PASS CODE (OTP)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 1.5,
                          color: AppColors.textDarkSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        entry.otp,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: AppColors.primary,
                          fontFamily: 'Poppins',
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Details rows
                      _PassDetailRow(label: 'Visitor', value: entry.name),
                      _PassDetailRow(label: 'Phone', value: entry.phone),
                      _PassDetailRow(label: 'Flat', value: entry.flat),
                      _PassDetailRow(label: 'Purpose', value: entry.purpose),
                      _PassDetailRow(
                          label: 'Expected',
                          value: '${entry.date} at ${entry.time}'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Share Button
                ElevatedButton.icon(
                  onPressed: _sharePass,
                  icon: const Icon(Icons.share_rounded),
                  label: const Text('Share Pass with Guest'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.residentPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PassDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _PassDetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textDarkSecondary,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
