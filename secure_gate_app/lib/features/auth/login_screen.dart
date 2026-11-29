import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/localization/app_translations.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/validators.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/orb_background.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String role;

  const LoginScreen({super.key, required this.role});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String _selectedSociety = 'Green Valley';
  List<String> _societies = [
    'Green Valley',
    'Palm Grove Residency',
    'Silver Heights',
    'Sunrise Apartments',
    'Royal Meadows',
    'Blue Ridge Society',
  ];

  @override
  void initState() {
    super.initState();
    _loadSocieties();
    final creds = _defaultCredentials;
    _usernameController.text = creds.$1;
    _passwordController.text = creds.$2;
  }

  Future<void> _loadSocieties() async {
    try {
      final repo = ref.read(authRepositoryProvider);
      final list = await repo.getSocieties();
      if (mounted && list.isNotEmpty) {
        setState(() {
          _societies = list;
          if (!_societies.contains(_selectedSociety)) {
            _selectedSociety = _societies.first;
          }
        });
      }
    } catch (_) {}
  }

  LinearGradient get _roleGradient {
    switch (widget.role.toLowerCase()) {
      case 'guard':
        return AppColors.guardGradient;
      case 'resident':
        return AppColors.residentGradient;
      case 'admin':
        return AppColors.adminGradient;
      default:
        return AppColors.brandGradient;
    }
  }

  String get _roleTitle {
    switch (widget.role.toLowerCase()) {
      case 'guard':
        return 'Guard Portal';
      case 'resident':
        return 'Resident Portal';
      case 'admin':
        return 'Admin Portal';
      default:
        return 'Login';
    }
  }

  (String, String) get _defaultCredentials {
    final role = widget.role.toLowerCase();
    final soc = _selectedSociety.toLowerCase();
    if (soc.contains('silver')) {
      if (role == 'guard') return ('sh_guard001', 'Guard@123');
      if (role == 'resident') return ('sh_resident_101', 'Res@123');
      return ('sh_admin', 'Admin@123');
    } else if (soc.contains('palm')) {
      if (role == 'guard') return ('pg_guard001', 'Guard@123');
      if (role == 'resident') return ('pg_resident_a1', 'Res@123');
      return ('pg_admin', 'Admin@123');
    } else if (soc.contains('sunrise')) {
      if (role == 'guard') return ('sa_guard001', 'Guard@123');
      if (role == 'resident') return ('sa_resident_1', 'Res@123');
      return ('sa_admin', 'Admin@123');
    } else if (soc.contains('royal')) {
      if (role == 'guard') return ('rm_guard001', 'Guard@123');
      if (role == 'resident') return ('rm_resident_101', 'Res@123');
      return ('rm_admin', 'Admin@123');
    } else if (soc.contains('blue')) {
      if (role == 'guard') return ('br_guard001', 'Guard@123');
      if (role == 'resident') return ('br_resident_101', 'Res@123');
      return ('br_admin', 'Admin@123');
    } else {
      if (role == 'guard') return ('guard001', 'Guard@123');
      if (role == 'resident') return ('resident_a101', 'Res@123');
      return ('admin', 'Admin@123');
    }
  }

  void _showErrorSnackBar(Object err) {
    final msg = err is ApiException ? err.message : err.toString();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: AppColors.error,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      await ref.read(currentUserProvider.notifier).login(
            username: _usernameController.text.trim(),
            password: _passwordController.text.trim(),
            role: widget.role.toLowerCase(),
            society: _selectedSociety,
          );
      final user = ref.read(currentUserProvider).value;
      if (user != null && mounted) {
        context.go('/shell');
      } else {
        final err = ref.read(currentUserProvider).error;
        if (mounted && err != null) {
          _showErrorSnackBar(err);
        }
      }
    } catch (e) {
      if (mounted) {
        _showErrorSnackBar(e);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tr = ref.watch(translationsProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: OrbBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        gradient: _roleGradient,
                        borderRadius: BorderRadius.circular(AppRadii.lg),
                        boxShadow: [
                          BoxShadow(
                            color: _roleGradient.colors.first
                                .withValues(alpha: 0.35),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.role == 'guard'
                            ? Icons.security_rounded
                            : (widget.role == 'resident'
                                ? Icons.home_rounded
                                : Icons.admin_panel_settings_rounded),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    _roleTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Sign in to access your dashboard',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark
                          ? AppColors.textDarkSecondary
                          : AppColors.textLightSecondary,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Society selector
                  DropdownButtonFormField<String>(
                    key: ValueKey(_selectedSociety),
                    initialValue: _selectedSociety,
                    decoration: const InputDecoration(
                      labelText: 'Select Society',
                      prefixIcon: Icon(Icons.location_city_rounded),
                      helperText: 'Choose your residential society',
                    ),
                    items: _societies.map((s) {
                      return DropdownMenuItem<String>(
                        value: s,
                        child: Text(s, style: const TextStyle(fontWeight: FontWeight.w500)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedSociety = val;
                          final creds = _defaultCredentials;
                          _usernameController.text = creds.$1;
                          _passwordController.text = creds.$2;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),

                  // Username
                  TextFormField(
                    controller: _usernameController,
                    validator: (v) => Validators.required(v, tr.username),
                    decoration: InputDecoration(
                      labelText: tr.username,
                      prefixIcon: const Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Password
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    validator: (v) => Validators.required(v, tr.password),
                    decoration: InputDecoration(
                      labelText: tr.password,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Submit
                  Container(
                    decoration: BoxDecoration(
                      gradient: _roleGradient,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      boxShadow: [
                        BoxShadow(
                          color: _roleGradient.colors.first
                              .withValues(alpha: 0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleLogin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              tr.login,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Role Credentials Card
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkCard.withValues(alpha: 0.7)
                          : AppColors.lightCard.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(
                        color: _roleGradient.colors.first.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.vpn_key_outlined,
                              size: 16,
                              color: _roleGradient.colors.first,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Login Credentials',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _roleGradient.colors.first,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            const Spacer(),
                            InkWell(
                              onTap: () {
                                final creds = _defaultCredentials;
                                _usernameController.text = creds.$1;
                                _passwordController.text = creds.$2;
                              },
                              borderRadius: BorderRadius.circular(4),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                child: Text(
                                  'Tap to autofill',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: _roleGradient.colors.first,
                                    decoration: TextDecoration.underline,
                                    fontFamily: 'Poppins',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(
                              'Society: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.textDarkSecondary
                                    : AppColors.textLightSecondary,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            Text(
                              _selectedSociety,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _roleGradient.colors.first,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'Username: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.textDarkSecondary
                                    : AppColors.textLightSecondary,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            SelectableText(
                              _defaultCredentials.$1,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'Password: ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.textDarkSecondary
                                    : AppColors.textLightSecondary,
                                fontFamily: 'Poppins',
                              ),
                            ),
                            SelectableText(
                              _defaultCredentials.$2,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                fontFamily: 'Poppins',
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
