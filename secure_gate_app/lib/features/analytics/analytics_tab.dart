import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/visitor.dart';
import '../../data/models/stats.dart';
import '../../data/repositories/providers.dart';
import '../../shared/widgets/glass_card.dart';
import '../../shared/widgets/stat_card.dart';
import '../../shared/widgets/section_header.dart';

final analyticsDataProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final aRepo = ref.watch(analyticsRepositoryProvider);
  final vRepo = ref.watch(visitorRepositoryProvider);
  final aRes = await aRepo.getAnalytics();
  final visitors = await vRepo.getVisitors();
  return {
    'stats': aRes['stats'] as SocietyStats,
    'visitors': visitors,
  };
});

class AnalyticsTab extends ConsumerWidget {
  const AnalyticsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(analyticsDataProvider);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(analyticsDataProvider),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: dataAsync.when(
          data: (data) {
            final stats = data['stats'] as SocietyStats;
            final visitors = data['visitors'] as List<Visitor>;

            final active = visitors.where((v) => v.isActive).length;
            final exited = visitors.where((v) => v.hasExited).length;

            // Compute purpose counts
            final Map<String, int> purposes = {};
            for (final v in visitors) {
              final p = v.purpose.isEmpty ? 'General' : v.purpose;
              purposes[p] = (purposes[p] ?? 0) + 1;
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionHeader(title: 'Overview Metrics'),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.15,
                  children: [
                    StatCard(
                      title: "Today's Traffic",
                      value: '${stats.todayCount}',
                      icon: Icons.trending_up_rounded,
                      accentColor: AppColors.primary,
                    ),
                    StatCard(
                      title: 'Active Inside',
                      value: '$active',
                      icon: Icons.meeting_room_outlined,
                      accentColor: AppColors.success,
                    ),
                    StatCard(
                      title: 'Exited Visitors',
                      value: '$exited',
                      icon: Icons.no_meeting_room_outlined,
                      accentColor: AppColors.secondary,
                    ),
                    StatCard(
                      title: 'Anomalies Flagged',
                      value: '${stats.alertCount}',
                      icon: Icons.warning_amber_rounded,
                      accentColor: AppColors.error,
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Visitor Status Breakdown (Pie Chart)
                const SectionHeader(title: 'Visitor Occupancy Split'),
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: SizedBox(
                    height: 180,
                    child: (active == 0 && exited == 0)
                        ? const Center(child: Text('No visitor log data available.'))
                        : Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: PieChart(
                                  PieChartData(
                                    sectionsSpace: 3,
                                    centerSpaceRadius: 36,
                                    sections: [
                                      PieChartSectionData(
                                        color: AppColors.success,
                                        value: active.toDouble(),
                                        title: '$active',
                                        radius: 40,
                                        titleStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                      PieChartSectionData(
                                        color: AppColors.secondary,
                                        value: exited.toDouble(),
                                        title: '$exited',
                                        radius: 40,
                                        titleStyle: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _Legend(
                                      color: AppColors.success,
                                      label: 'Active ($active)',
                                    ),
                                    const SizedBox(height: 8),
                                    _Legend(
                                      color: AppColors.secondary,
                                      label: 'Exited ($exited)',
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
                const SizedBox(height: 24),

                // Purpose Distribution
                const SectionHeader(title: 'Top Entry Purposes'),
                GlassCard(
                  child: Column(
                    children: purposes.entries.map((e) {
                      final pct = visitors.isNotEmpty
                          ? (e.value / visitors.length) * 100
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  e.key,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${e.value} (${pct.toStringAsFixed(0)}%)',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textDarkSecondary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            LinearProgressIndicator(
                              value: pct / 100,
                              backgroundColor: AppColors.darkBorder,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.primary,
                              ),
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
