import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/security_alert.dart';
import '../../data/models/emergency.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/empty_state.dart';
import '../emergency/emergency_sheet.dart';

final alertsDataProvider =
    FutureProvider.autoDispose<List<SecurityAlert>>((ref) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  final res = await repo.getAnalytics();
  return res['alerts'] as List<SecurityAlert>;
});

final emergenciesProvider =
    FutureProvider.autoDispose<List<Emergency>>((ref) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  return repo.getEmergencies();
});

class AlertsScreen extends ConsumerStatefulWidget {
  const AlertsScreen({super.key});

  @override
  ConsumerState<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends ConsumerState<AlertsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alertsAsync = ref.watch(alertsDataProvider);
    final emergenciesAsync = ref.watch(emergenciesProvider);
    final user = ref.watch(currentUserProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alerts & Emergencies'),
        actions: [
          IconButton(
            icon: const Icon(Icons.emergency_share_rounded, color: AppColors.error),
            onPressed: () => showEmergencySheet(context),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'AI Anomalies'),
            Tab(text: 'SOS Emergencies'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: AI Anomaly Alerts
          RefreshIndicator(
            onRefresh: () async => ref.invalidate(alertsDataProvider),
            child: alertsAsync.when(
              data: (alerts) {
                if (alerts.isEmpty) {
                  return const EmptyState(
                    icon: Icons.verified_user_outlined,
                    title: 'All Clear',
                    message:
                        'No anomalous or suspicious gate entries detected.',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${alerts.length} Flagged Entries',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final repo = ref.read(analyticsRepositoryProvider);
                            await repo.ackAllCurrentAlerts();
                            ref.invalidate(alertsDataProvider);
                          },
                          child: const Text('Dismiss All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...alerts.map((a) {
                      final color = a.isCritical
                          ? AppColors.error
                          : (a.isHigh ? AppColors.warning : AppColors.primary);

                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        borderColor: color.withValues(alpha: 0.5),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      a.isCritical
                                          ? Icons.dangerous_rounded
                                          : Icons.warning_amber_rounded,
                                      color: color,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      a.type,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(Icons.check_rounded,
                                      size: 18),
                                  tooltip: 'Acknowledge',
                                  onPressed: () async {
                                    final repo =
                                        ref.read(analyticsRepositoryProvider);
                                    await repo.ackAlert(a.type, a.message);
                                    ref.invalidate(alertsDataProvider);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              a.message,
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (a.type == 'FREQUENT_VISIT' &&
                                user?.isResident == true) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () {
                                  // Mark as trusted
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Phone marked as trusted relative!'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.favorite_outline_rounded,
                                    size: 16),
                                label: const Text(
                                  'Mark as Trusted Relative',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),

          // Tab 2: Emergencies Feed
          RefreshIndicator(
            onRefresh: () async => ref.invalidate(emergenciesProvider),
            child: emergenciesAsync.when(
              data: (emergencies) {
                if (emergencies.isEmpty) {
                  return const EmptyState(
                    icon: Icons.shield_outlined,
                    title: 'No Active Emergencies',
                    message:
                        'No emergency SOS alerts have been triggered recently.',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Police / Ambulance 112 quick dial banner
                    GlassCard(
                      borderColor: AppColors.error,
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Row(
                            children: [
                              Icon(Icons.phone_in_talk_rounded,
                                  color: AppColors.error, size: 24),
                              SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Emergency Hotline: 112',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'National Police, Fire & Ambulance',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textDarkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          ElevatedButton(
                            onPressed: () async {
                              final url = Uri.parse('tel:112');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                            ),
                            child: const Text('Call 112'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    ...emergencies.map((em) {
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        borderColor: AppColors.error.withValues(alpha: 0.6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.warning_rounded,
                                        color: AppColors.error, size: 20),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${em.type.toUpperCase()} ALERT',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.error,
                                      ),
                                    ),
                                  ],
                                ),
                                if (user?.isAdmin == true)
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: AppColors.error,
                                        size: 18),
                                    onPressed: () async {
                                      final repo = ref.read(
                                          analyticsRepositoryProvider);
                                      await repo.deleteEmergency(em.id);
                                      ref.invalidate(emergenciesProvider);
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              em.description,
                              style: const TextStyle(fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Triggered by: ${em.triggeredName ?? em.triggeredBy ?? 'Unknown'} (${em.triggeredFlat ?? em.role ?? ''}) • ${Formatters.relativeTime(em.time)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textDarkSecondary,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
