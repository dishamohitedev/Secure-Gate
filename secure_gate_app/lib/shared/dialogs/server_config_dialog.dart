import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../data/repositories/providers.dart';

class ServerConfigDialog extends ConsumerStatefulWidget {
  const ServerConfigDialog({super.key});

  @override
  ConsumerState<ServerConfigDialog> createState() => _ServerConfigDialogState();
}

class _ServerConfigDialogState extends ConsumerState<ServerConfigDialog> {
  late final TextEditingController _controller;
  bool _testing = false;
  String? _testResult;
  bool? _testSuccess;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(serverUrlProvider));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _testResult = null;
      _testSuccess = null;
    });

    final url = _controller.text.trim();
    final ok = await ApiClient.ping(url);

    if (mounted) {
      setState(() {
        _testing = false;
        _testSuccess = ok;
        _testResult = ok
            ? 'Connected successfully to backend!'
            : 'Could not reach server. Verify PC & phone are on the same Wi-Fi.';
      });
    }
  }

  void _applyPreset(String url) {
    setState(() {
      _controller.text = url;
      _testResult = null;
      _testSuccess = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.dns_rounded, size: 24),
          SizedBox(width: 8),
          Text('Server Connection', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Select your server or enter your PC IP address to connect from your phone:',
              style: TextStyle(fontSize: 13, color: Colors.grey),
            ),
            const SizedBox(height: 12),

            // Preset chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.wifi_rounded, size: 16),
                  label: const Text('Current Wi-Fi (10.88.116.89)', style: TextStyle(fontSize: 11)),
                  onPressed: () => _applyPreset('http://10.88.116.89:5000/api'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.wifi_rounded, size: 16),
                  label: const Text('Home Wi-Fi (192.168.1.42)', style: TextStyle(fontSize: 11)),
                  onPressed: () => _applyPreset('http://192.168.1.42:5000/api'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.usb_rounded, size: 16),
                  label: const Text('USB Cable (127.0.0.1)', style: TextStyle(fontSize: 11)),
                  onPressed: () => _applyPreset('http://127.0.0.1:5000/api'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.phone_android_rounded, size: 16),
                  label: const Text('Emulator (10.0.2.2)', style: TextStyle(fontSize: 11)),
                  onPressed: () => _applyPreset('http://10.0.2.2:5000/api'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // URL input
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                labelText: 'Backend API URL',
                hintText: 'http://192.168.1.42:5000/api',
                prefixIcon: const Icon(Icons.link_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
            ),
            const SizedBox(height: 10),

            // Test button
            OutlinedButton.icon(
              onPressed: _testing ? null : _testConnection,
              icon: _testing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.network_check_rounded, size: 16),
              label: Text(_testing ? 'Testing...' : 'Test Connection'),
            ),

            if (_testResult != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (_testSuccess == true ? AppColors.success : AppColors.error)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
                child: Row(
                  children: [
                    Icon(
                      _testSuccess == true
                          ? Icons.check_circle_rounded
                          : Icons.error_outline_rounded,
                      size: 16,
                      color: _testSuccess == true ? AppColors.success : AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testResult!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _testSuccess == true ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final url = _controller.text.trim();
            ref.read(serverUrlProvider.notifier).setUrl(url);
            Navigator.pop(context);
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Server updated to $url'),
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: const Text('Save & Apply'),
        ),
      ],
    );
  }
}

Future<void> showServerConfigDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => const ServerConfigDialog(),
  );
}
