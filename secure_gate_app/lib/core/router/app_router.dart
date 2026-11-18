import 'package:go_router/go_router.dart';
import '../../data/models/pre_registration.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/welcome/welcome_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/shell/shell_screen.dart';
import '../../features/prereg/pass_screen.dart';
import '../../features/entry/qr_scan_screen.dart';
import '../../features/alerts/alerts_screen.dart';
import '../../features/blacklist/blacklist_screen.dart';
import '../../features/settings/settings_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/welcome',
      builder: (context, state) => const WelcomeScreen(),
    ),
    GoRoute(
      path: '/login/:role',
      builder: (context, state) {
        final role = state.pathParameters['role'] ?? 'guard';
        return LoginScreen(role: role);
      },
    ),
    GoRoute(
      path: '/shell',
      builder: (context, state) => const ShellScreen(),
    ),
    GoRoute(
      path: '/pass',
      builder: (context, state) {
        final entry = state.extra as PreRegistration;
        return PassScreen(entry: entry);
      },
    ),
    GoRoute(
      path: '/qr-scan',
      builder: (context, state) => const QrScanScreen(),
    ),
    GoRoute(
      path: '/alerts',
      builder: (context, state) => const AlertsScreen(),
    ),
    GoRoute(
      path: '/blacklist',
      builder: (context, state) => const BlacklistScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
  ],
);
