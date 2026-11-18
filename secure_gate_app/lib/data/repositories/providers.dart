import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/token_store.dart';
import '../../core/storage/cache_store.dart';
import '../../core/storage/prefs.dart';
import '../models/user.dart';
import 'auth_repository.dart';
import 'visitor_repository.dart';
import 'prereg_repository.dart';
import 'locker_repository.dart';
import 'vendor_repository.dart';
import 'analytics_repository.dart';

// Foundation Providers
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('Initialize in main()');
});

final tokenStoreProvider = Provider<TokenStore>((ref) => TokenStore());

final cacheStoreProvider = Provider<CacheStore>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return CacheStore(prefs);
});

final prefsProvider = Provider<Prefs>((ref) {
  final sp = ref.watch(sharedPreferencesProvider);
  return Prefs(sp);
});

// App Settings Notifiers
class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => ref.watch(prefsProvider).themeMode;

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    await ref.read(prefsProvider).setThemeMode(mode);
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

class LocaleNotifier extends Notifier<Locale?> {
  @override
  Locale? build() => ref.watch(prefsProvider).locale;

  Future<void> setLocale(Locale? loc) async {
    state = loc;
    await ref.read(prefsProvider).setLocale(loc);
  }
}

final localeProvider =
    NotifierProvider<LocaleNotifier, Locale?>(LocaleNotifier.new);

class DemoModeNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(prefsProvider).demoMode;

  Future<void> toggle() async {
    final next = !state;
    state = next;
    await ref.read(prefsProvider).setDemoMode(next);
  }
}

final demoModeProvider =
    NotifierProvider<DemoModeNotifier, bool>(DemoModeNotifier.new);

class ServerUrlNotifier extends Notifier<String> {
  @override
  String build() => ref.watch(prefsProvider).serverUrl;

  Future<void> setUrl(String url) async {
    state = url.trim();
    await ref.read(prefsProvider).setServerUrl(url);
  }
}

final serverUrlProvider =
    NotifierProvider<ServerUrlNotifier, String>(ServerUrlNotifier.new);

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStore = ref.watch(tokenStoreProvider);
  return ApiClient(
    tokenStore: tokenStore,
    getBaseUrl: () => ref.watch(serverUrlProvider),
  );
});

// Repositories
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  final tokenStore = ref.watch(tokenStoreProvider);
  if (isDemo) return DemoAuthRepository(tokenStore);
  final client = ref.watch(apiClientProvider);
  return ApiAuthRepository(client, tokenStore);
});

final visitorRepositoryProvider = Provider<VisitorRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isDemo) return DemoVisitorRepository();
  final client = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheStoreProvider);
  return ApiVisitorRepository(client, cache);
});

final preRegRepositoryProvider = Provider<PreRegRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isDemo) return DemoPreRegRepository();
  final client = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheStoreProvider);
  return ApiPreRegRepository(client, cache);
});

final lockerRepositoryProvider = Provider<LockerRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isDemo) return DemoLockerRepository();
  final client = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheStoreProvider);
  return ApiLockerRepository(client, cache);
});

final vendorRepositoryProvider = Provider<VendorRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isDemo) return DemoVendorRepository();
  final client = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheStoreProvider);
  return ApiVendorRepository(client, cache);
});

final analyticsRepositoryProvider = Provider<AnalyticsRepository>((ref) {
  final isDemo = ref.watch(demoModeProvider);
  if (isDemo) return DemoAnalyticsRepository();
  final client = ref.watch(apiClientProvider);
  final cache = ref.watch(cacheStoreProvider);
  return ApiAnalyticsRepository(client, cache);
});

// Current User State Management (AsyncNotifier)
class CurrentUserNotifier extends AsyncNotifier<User?> {
  @override
  Future<User?> build() async {
    final repo = ref.watch(authRepositoryProvider);
    return repo.getMe();
  }

  Future<void> login({
    required String username,
    required String password,
    required String role,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repo = ref.read(authRepositoryProvider);
      return await repo.login(
        username: username,
        password: password,
        role: role,
      );
    });
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.logout();
    state = const AsyncValue.data(null);
  }
}

final currentUserProvider =
    AsyncNotifierProvider<CurrentUserNotifier, User?>(CurrentUserNotifier.new);
