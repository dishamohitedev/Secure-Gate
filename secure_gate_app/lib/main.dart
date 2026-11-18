import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/notifications/notification_service.dart';
import 'data/repositories/providers.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize persistent preferences
  final prefs = await SharedPreferences.getInstance();

  // Initialize notifications
  final notificationService = NotificationService();
  try {
    await notificationService.init();
  } catch (_) {}

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const SecureGateApp(),
    ),
  );
}
