import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/notifications/alerts_manager.dart';
import '../../core/theme/tokens.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/security_alert.dart';
import '../../data/models/emergency.dart';
import '../../data/models/trusted_phone.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/empty_state.dart';
import '../emergency/emergency_sheet.dart';
import '../home/home_tab.dart' show homeStatsProvider;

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

final trustedPhonesProvider =
    FutureProvider.autoDispose<List<TrustedPhone>>((ref) async {
  final repo = ref.watch(analyticsRepositoryProvider);
  return repo.getTrustedPhones();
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
    _tabController = TabController(length: 3, vsync: this);
    // Mark the initially selected tab's items as seen
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(alertsManagerProvider.notifier).markAnomaliesSeen();
    });
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        if (_tabController.index == 0) {
          ref.read(alertsManagerProvider.notifier).markAnomaliesSeen();
        } else if (_tabController.index == 1) {
          ref.read(alertsManagerProvider.notifier).markEmergenciesSeen();
        }
      }
    });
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
    final alertsState = ref.watch(alertsManagerProvider);
    final unreadAnomalies = alertsState.unreadAnomalyCount;
    final unreadEmergencies = alertsState.unreadEmergencyCount;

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
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelPadding: const EdgeInsets.symmetric(horizontal: 12),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Security Alerts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  if (unreadAnomalies > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        unreadAnomalies > 99 ? '99+' : unreadAnomalies.toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('SOS Emergencies', style: TextStyle(fontSize: 13)),
                  if (unreadEmergencies > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: AppColors.error,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        unreadEmergencies > 99 ? '99+' : unreadEmergencies.toString(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Tab(
              child: Text('Trusted List', style: TextStyle(fontSize: 13)),
            ),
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
                        'No security alerts or missing parcels reported.',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${alerts.length} Flagged Alerts',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final repo = ref.read(analyticsRepositoryProvider);
                            try {
                              await repo.ackAllCurrentAlerts();
                              ref.invalidate(alertsDataProvider);
                              ref.invalidate(homeStatsProvider);
                              await ref
                                  .read(alertsManagerProvider.notifier)
                                  .fetchAlerts();
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('All alerts dismissed'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Failed to dismiss: $e'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              }
                            }
                          },
                          icon: const Icon(Icons.done_all_rounded, size: 16),
                          label: const Text('Dismiss All'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...alerts.map((a) {
                      final color = (a.type == 'PARCEL_MISSING' || a.isCritical)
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
                                      a.type == 'PARCEL_MISSING'
                                          ? Icons.inventory_2_rounded
                                          : (a.isCritical
                                              ? Icons.dangerous_rounded
                                              : Icons.warning_amber_rounded),
                                      color: color,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      a.type == 'PARCEL_MISSING'
                                          ? 'PARCEL MISSING ALERT'
                                          : a.type.replaceAll('_', ' '),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                        color: color,
                                      ),
                                    ),
                                  ],
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close_rounded,
                                      size: 20,
                                      color: AppColors.textDarkSecondary),
                                  tooltip: 'Dismiss alert',
                                  onPressed: () async {
                                    final repo =
                                        ref.read(analyticsRepositoryProvider);
                                    try {
                                      await repo.ackAlert(a.type, a.message,
                                          id: a.alertKey);
                                      ref.invalidate(alertsDataProvider);
                                      ref.invalidate(homeStatsProvider);
                                      await ref
                                          .read(alertsManagerProvider.notifier)
                                          .fetchAlerts();
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text('Alert dismissed'),
                                            duration: Duration(seconds: 1),
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          SnackBar(
                                            content:
                                                Text('Failed to dismiss: $e'),
                                            backgroundColor: AppColors.error,
                                          ),
                                        );
                                      }
                                    }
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
                                onPressed: () async {
                                  final repo =
                                      ref.read(analyticsRepositoryProvider);
                                  final phone = a.phone ?? '';
                                  final flat = user?.flat ?? (a.flats.isNotEmpty ? a.flats.first : '');
                                  if (phone.isEmpty || flat.isEmpty) return;
                                  try {
                                    await repo.addTrustedPhone(
                                        phone: phone, flat: flat);
                                    ref.invalidate(alertsDataProvider);
                                    ref.invalidate(trustedPhonesProvider);
                                    ref.invalidate(homeStatsProvider);
                                    await ref
                                        .read(alertsManagerProvider.notifier)
                                        .fetchAlerts();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                              'Phone $phone confirmed as trusted relative for flat $flat! Alert cleared.'),
                                          backgroundColor: AppColors.secondary,
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text('Failed: $e'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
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
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.phone_in_talk_rounded,
                              color: AppColors.error, size: 22),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Emergency Hotline: 112',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Police, Fire & Ambulance',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textDarkSecondary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: () async {
                              final url = Uri.parse('tel:112');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url);
                              }
                            },
                            icon: const Icon(Icons.call, size: 14),
                            label: const Text('112', style: TextStyle(fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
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

          // Tab 3: Trusted Relatives List
          RefreshIndicator(
            onRefresh: () async => ref.invalidate(trustedPhonesProvider),
            child: ref.watch(trustedPhonesProvider).when(
              data: (trustedList) {
                // Filter by resident's flat if resident
                final displayList = user?.isResident == true && (user?.flat.isNotEmpty ?? false)
                    ? trustedList.where((t) => t.flat.toUpperCase() == user!.flat.toUpperCase()).toList()
                    : trustedList;

                if (displayList.isEmpty) {
                  return const EmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'No Trusted Relatives',
                    message:
                        'No frequent visitor numbers have been marked as trusted relatives yet. Marking a frequent visitor as a trusted relative exempts them from frequent visit security alerts.',
                  );
                }

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        '${displayList.length} Trusted Relative${displayList.length == 1 ? '' : 's'} Registered',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    ...displayList.map((t) {
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 10),
                        borderColor: AppColors.secondary.withValues(alpha: 0.5),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.secondary.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.favorite_rounded,
                                color: AppColors.secondary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.phone,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Flat: ${t.flat} • Confirmed by ${t.confirmedBy ?? 'Resident'}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textDarkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (user?.isResident == true || user?.isAdmin == true)
                              IconButton(
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppColors.error, size: 20),
                                tooltip: 'Remove from trusted',
                                onPressed: () async {
                                  if (t.id == null) return;
                                  final repo = ref.read(analyticsRepositoryProvider);
                                  try {
                                    await repo.deleteTrustedPhone(t.id!);
                                    ref.invalidate(trustedPhonesProvider);
                                    ref.invalidate(alertsDataProvider);
                                    ref.invalidate(homeStatsProvider);
                                    await ref.read(alertsManagerProvider.notifier).fetchAlerts();
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text('Removed from trusted relatives list'),
                                          duration: Duration(seconds: 1),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text('Failed to remove: $e'),
                                          backgroundColor: AppColors.error,
                                        ),
                                      );
                                    }
                                  }
                                },
                              ),
                          ],
                        ),
                      );
                    }),
                  ],
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }
}
