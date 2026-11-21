import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/notifications/notification_service.dart';
import '../../data/models/emergency.dart';
import '../../data/models/security_alert.dart';
import '../../data/repositories/providers.dart';

class AlertsState {
  final List<SecurityAlert> anomalies;
  final List<Emergency> emergencies;
  final Set<String> seenAnomalyIds;
  final Set<String> seenEmergencyIds;
  final Set<String> seenLeftFlatVisitorIds;
  final Set<String> seenExitedVisitorIds;
  final bool isLoading;

  const AlertsState({
    this.anomalies = const [],
    this.emergencies = const [],
    this.seenAnomalyIds = const {},
    this.seenEmergencyIds = const {},
    this.seenLeftFlatVisitorIds = const {},
    this.seenExitedVisitorIds = const {},
    this.isLoading = false,
  });

  int get unreadAnomalyCount {
    return anomalies
        .where((a) => !seenAnomalyIds.contains('${a.type}_${a.phone ?? a.message}'))
        .length;
  }

  int get unreadEmergencyCount {
    return emergencies
        .where((e) => !seenEmergencyIds.contains(e.id))
        .length;
  }

  int get totalUnreadCount => unreadAnomalyCount + unreadEmergencyCount;

  bool get hasUnread => totalUnreadCount > 0;

  AlertsState copyWith({
    List<SecurityAlert>? anomalies,
    List<Emergency>? emergencies,
    Set<String>? seenAnomalyIds,
    Set<String>? seenEmergencyIds,
    Set<String>? seenLeftFlatVisitorIds,
    Set<String>? seenExitedVisitorIds,
    bool? isLoading,
  }) {
    return AlertsState(
      anomalies: anomalies ?? this.anomalies,
      emergencies: emergencies ?? this.emergencies,
      seenAnomalyIds: seenAnomalyIds ?? this.seenAnomalyIds,
      seenEmergencyIds: seenEmergencyIds ?? this.seenEmergencyIds,
      seenLeftFlatVisitorIds:
          seenLeftFlatVisitorIds ?? this.seenLeftFlatVisitorIds,
      seenExitedVisitorIds:
          seenExitedVisitorIds ?? this.seenExitedVisitorIds,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AlertsNotifier extends Notifier<AlertsState> {
  final NotificationService _notificationService = NotificationService();
  Timer? _pollingTimer;
  bool _hasInitialLoaded = false;
  String? _lastTrackedUser;

  @override
  AlertsState build() {
    ref.onDispose(() {
      _pollingTimer?.cancel();
    });

    _init();
    return const AlertsState();
  }

  Future<void> _init() async {
    await _notificationService.init();
    await fetchAlerts();
    // Poll every 5 seconds for real-time emergencies and anomalies
    _pollingTimer = Timer.periodic(const Duration(seconds: 5), (_) => fetchAlerts());
  }

  Future<void> fetchAlerts({bool showNotification = true}) async {
    final user = ref.read(currentUserProvider).value;
    if (user == null) return;

    final currentUserKey = '${user.username}_${user.role}';
    final isNewUserSession = _lastTrackedUser != currentUserKey;
    if (isNewUserSession) {
      _lastTrackedUser = currentUserKey;
    }

    try {
      final repo = ref.read(analyticsRepositoryProvider);
      final res = await repo.getAnalytics();
      final latestAnomalies = (res['alerts'] as List<SecurityAlert>?) ?? [];
      final latestEmergencies = await repo.getEmergencies();

      // Check visitor movements
      final visitorRepo = ref.read(visitorRepositoryProvider);
      final latestVisitors = await visitorRepo.getVisitors();

      // Check for brand new emergencies to trigger push notifications
      if (_hasInitialLoaded && showNotification) {
        for (final em in latestEmergencies) {
          if (!state.seenEmergencyIds.contains(em.id) &&
              !state.emergencies.any((existing) => existing.id == em.id)) {
            // Trigger local push notification
            final typeLabel = em.type.toUpperCase().replaceAll('_', ' ');
            final triggerDesc = em.triggeredName != null
                ? 'by ${em.triggeredName} (${em.triggeredFlat ?? em.role ?? ''})'
                : '';
            final body = em.description.isNotEmpty
                ? '${em.description} $triggerDesc'.trim()
                : 'Emergency SOS triggered $triggerDesc'.trim();

            await _notificationService.showNotification(
              id: em.id.hashCode,
              title: '🚨 SOS ALERT: $typeLabel',
              body: body,
            );
          }
        }

        // Check for brand new critical anomalies
        for (final anom in latestAnomalies) {
          final anomId = '${anom.type}_${anom.phone ?? anom.message}';
          if (!state.seenAnomalyIds.contains(anomId) &&
              !state.anomalies.any((existing) =>
                  '${existing.type}_${existing.phone ?? existing.message}' == anomId)) {
            if (anom.isCritical || anom.isHigh) {
              await _notificationService.showNotification(
                id: anomId.hashCode,
                title: '⚠️ Security Anomaly Detected',
                body: anom.message,
              );
            }
          }
        }

        // Visitor transitions
        if (!isNewUserSession) {
          // Guard/Admin: notify when resident marks visitor left flat
          if (user.isGuard || user.isAdmin) {
            for (final v in latestVisitors) {
              if (v.hasLeftFlat && !v.hasExited) {
                if (!state.seenLeftFlatVisitorIds.contains(v.id)) {
                  await _notificationService.showNotification(
                    id: ('left_flat_${v.id}').hashCode,
                    title: '🚶 Visitor Left Flat ${v.flat}',
                    body:
                        '${v.name} has left flat ${v.flat} and is heading to the gate.',
                  );
                }
              }
            }
          }

          // Resident: notify when guard confirms visitor gate exit
          if (user.isResident) {
            for (final v in latestVisitors) {
              if (v.hasExited || v.status == 'exited') {
                if (!state.seenExitedVisitorIds.contains(v.id)) {
                  await _notificationService.showNotification(
                    id: ('exit_${v.id}').hashCode,
                    title: '🚪 Visitor Left Main Gate',
                    body:
                        '${v.name} has exited the society through the main gate.',
                  );
                }
              }
            }
          }
        }
      }

      final allLeftFlatIds = latestVisitors
          .where((v) => v.hasLeftFlat)
          .map((v) => v.id)
          .toSet();
      final allExitedIds = latestVisitors
          .where((v) => v.hasExited || v.status == 'exited')
          .map((v) => v.id)
          .toSet();

      state = state.copyWith(
        anomalies: latestAnomalies,
        emergencies: latestEmergencies,
        seenLeftFlatVisitorIds: isNewUserSession
            ? allLeftFlatIds
            : <String>{...state.seenLeftFlatVisitorIds, ...allLeftFlatIds},
        seenExitedVisitorIds: isNewUserSession
            ? allExitedIds
            : <String>{...state.seenExitedVisitorIds, ...allExitedIds},
      );

      _hasInitialLoaded = true;
    } catch (_) {
      // Silently handle transient connection issues during polling
    }
  }

  void markAnomaliesSeen() {
    final allAnomalyIds = state.anomalies
        .map((a) => '${a.type}_${a.phone ?? a.message}')
        .toSet();
    state = state.copyWith(
      seenAnomalyIds: <String>{...state.seenAnomalyIds, ...allAnomalyIds},
    );
  }

  void markEmergenciesSeen() {
    final allEmergencyIds = state.emergencies.map((e) => e.id).toSet();
    state = state.copyWith(
      seenEmergencyIds: <String>{...state.seenEmergencyIds, ...allEmergencyIds},
    );
  }

  void markAllSeen() {
    markAnomaliesSeen();
    markEmergenciesSeen();
  }
}

final alertsManagerProvider =
    NotifierProvider<AlertsNotifier, AlertsState>(AlertsNotifier.new);
