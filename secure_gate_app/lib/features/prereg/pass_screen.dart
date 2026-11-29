import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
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
        'Show this QR pass or code at the security gate for seamless entry.';

    try {
      const double imageSize = 640;
      const double padding = 40;
      const double qrSize = imageSize - (padding * 2);

      final qrPainter = QrPainter(
        data: entry.otp,
        version: QrVersions.auto,
        gapless: true,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: Color(0xFF000000),
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Color(0xFF000000),
        ),
      );

      // Record a solid white background card behind the QR code
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      // 1. Fill solid white background
      final bgPaint = Paint()..color = const Color(0xFFFFFFFF);
      canvas.drawRect(const Rect.fromLTWH(0, 0, imageSize, imageSize), bgPaint);

      // 2. Draw the QR code centered on the canvas
      canvas.save();
      canvas.translate(padding, padding);
      qrPainter.paint(canvas, const Size(qrSize, qrSize));
      canvas.restore();

      final picture = recorder.endRecording();
      final image = await picture.toImage(imageSize.toInt(), imageSize.toInt());
      final picData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (picData != null) {
        final tempDir = await getTemporaryDirectory();
        final qrFile = File('${tempDir.path}/securegate_pass_${entry.otp}.png');
        await qrFile.writeAsBytes(picData.buffer.asUint8List(), flush: true);

        await SharePlus.instance.share(ShareParams(
          text: text,
          subject: 'Secure Gate Pass for Flat ${entry.flat}',
          files: [XFile(qrFile.path, mimeType: 'image/png')],
        ));
        return;
      }
    } catch (_) {}

    // Fallback to text share if image generation fails
    try {
      await SharePlus.instance.share(ShareParams(
        text: text,
        subject: 'Secure Gate Pass for Flat ${entry.flat}',
      ));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isVendor = entry.name.contains('[Vendor]') ||
        entry.purpose.toLowerCase().contains('service') ||
        entry.purpose.toLowerCase().contains('vendor');
    final cleanName = entry.name
        .replaceFirst('[Vendor] ', '')
        .replaceFirst('[Vendor]', '')
        .trim();

    return Scaffold(
      appBar: AppBar(
        title: Text(isVendor ? 'Vendor Gate Pass' : 'Visitor Gate Pass'),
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
                  borderColor: isVendor
                      ? AppColors.secondary.withValues(alpha: 0.5)
                      : AppColors.primary.withValues(alpha: 0.5),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isVendor ? 'VENDOR GATE PASS' : 'SECURE GATE PASS',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1,
                                  color: isVendor ? AppColors.secondary : AppColors.primary,
                                  fontFamily: 'Poppins',
                                ),
                              ),
                              Text(
                                isVendor ? 'Official Service Entry Token' : 'Residential Entry Token',
                                style: const TextStyle(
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
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          entry.otp,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 8,
                            color: isVendor ? AppColors.secondary : AppColors.primary,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 12),

                      // Details rows
                      _PassDetailRow(label: isVendor ? 'Vendor' : 'Visitor', value: cleanName),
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
                  label: Text(isVendor ? 'Share Pass with Vendor' : 'Share Pass with Guest'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isVendor ? AppColors.secondary : AppColors.residentPrimary,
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
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textDarkSecondary,
                fontFamily: 'Poppins',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: 'Poppins',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
