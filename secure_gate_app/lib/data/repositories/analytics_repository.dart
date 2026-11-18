import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/stats.dart';
import '../models/security_alert.dart';
import '../models/emergency.dart';
import '../models/blacklist_item.dart';
import '../demo/demo_data.dart';

abstract class AnalyticsRepository {
  Future<Map<String, dynamic>> getAnalytics();
  Future<void> ackAlert(String type, String message);
  Future<void> ackAllCurrentAlerts();

  Future<List<Emergency>> getEmergencies();
  Future<Emergency> sendEmergency({
    required String type,
    String? description,
    String? triggeredName,
    String? triggeredFlat,
  });
  Future<void> deleteEmergency(String id);

  Future<List<BlacklistItem>> getBlacklist();
  Future<void> addBlacklist({required String phone, required String reason});
  Future<void> deleteBlacklist(int id);
}

class ApiAnalyticsRepository implements AnalyticsRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiAnalyticsRepository(this._client, this._cache);

  @override
  Future<Map<String, dynamic>> getAnalytics() async {
    try {
      final res = await _client.get('/analytics');
      final data = res.data as Map<String, dynamic>;
      final stats =
          SocietyStats.fromJson(data['stats'] as Map<String, dynamic>? ?? {});
      final alerts = (data['alerts'] as List? ?? [])
          .map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
          .toList();
      await _cache.putJson('analytics_stats', data['stats']);
      await _cache.putJson('analytics_alerts', data['alerts']);
      return {'stats': stats, 'alerts': alerts};
    } catch (_) {
      final cachedStats = _cache.getJson('analytics_stats');
      final cachedAlerts = _cache.getJson('analytics_alerts');
      final stats = cachedStats is Map<String, dynamic>
          ? SocietyStats.fromJson(cachedStats)
          : const SocietyStats();
      final alerts = cachedAlerts is List
          ? cachedAlerts
              .map((a) => SecurityAlert.fromJson(a as Map<String, dynamic>))
              .toList()
          : <SecurityAlert>[];
      return {'stats': stats, 'alerts': alerts};
    }
  }

  @override
  Future<void> ackAlert(String type, String message) async {
    await _client.post(
      '/alerts/ack',
      data: {'type': type, 'message': message},
    );
  }

  @override
  Future<void> ackAllCurrentAlerts() async {
    await _client.post('/alerts/ack-current');
  }

  @override
  Future<List<Emergency>> getEmergencies() async {
    try {
      final res = await _client.get('/emergencies');
      final data = res.data as Map<String, dynamic>;
      final list = (data['emergencies'] as List? ?? [])
          .map((e) => Emergency.fromJson(e as Map<String, dynamic>))
          .toList();
      await _cache.putJson('emergencies', data['emergencies']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('emergencies');
      if (cached is List) {
        return cached
            .map((e) => Emergency.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<Emergency> sendEmergency({
    required String type,
    String? description,
    String? triggeredName,
    String? triggeredFlat,
  }) async {
    final res = await _client.post(
      '/emergency',
      data: {
        'type': type,
        'description': description ?? '',
        'triggered_name': ?triggeredName,
        'triggered_flat': ?triggeredFlat,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return Emergency.fromJson(data['alert'] as Map<String, dynamic>);
  }

  @override
  Future<void> deleteEmergency(String id) async {
    await _client.delete('/emergencies/$id');
  }

  @override
  Future<List<BlacklistItem>> getBlacklist() async {
    try {
      final res = await _client.get('/blacklist');
      final data = res.data as Map<String, dynamic>;
      final list = (data['blacklist'] as List? ?? [])
          .map((b) => BlacklistItem.fromJson(b as Map<String, dynamic>))
          .toList();
      await _cache.putJson('blacklist', data['blacklist']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('blacklist');
      if (cached is List) {
        return cached
            .map((b) => BlacklistItem.fromJson(b as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<void> addBlacklist({
    required String phone,
    required String reason,
  }) async {
    await _client.post(
      '/blacklist',
      data: {'phone': phone, 'reason': reason},
    );
  }

  @override
  Future<void> deleteBlacklist(int id) async {
    await _client.delete('/blacklist/$id');
  }
}

class DemoAnalyticsRepository implements AnalyticsRepository {
  @override
  Future<Map<String, dynamic>> getAnalytics() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return {
      'stats': DemoData.stats,
      'alerts': List<SecurityAlert>.from(DemoData.alerts),
    };
  }

  @override
  Future<void> ackAlert(String type, String message) async {
    await Future.delayed(const Duration(milliseconds: 200));
    DemoData.alerts.removeWhere((a) => a.type == type && a.message == message);
  }

  @override
  Future<void> ackAllCurrentAlerts() async {
    await Future.delayed(const Duration(milliseconds: 200));
    DemoData.alerts.clear();
  }

  @override
  Future<List<Emergency>> getEmergencies() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<Emergency>.from(DemoData.emergencies);
  }

  @override
  Future<Emergency> sendEmergency({
    required String type,
    String? description,
    String? triggeredName,
    String? triggeredFlat,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final em = Emergency(
      id: 'em${DateTime.now().millisecondsSinceEpoch % 10000}',
      type: type,
      description: description ?? '',
      triggeredBy: 'demo_user',
      triggeredName: triggeredName ?? 'Demo User',
      triggeredFlat: triggeredFlat ?? 'Demo Flat',
      role: 'resident',
      time: DateTime.now().toIso8601String(),
    );
    DemoData.emergencies.insert(0, em);
    return em;
  }

  @override
  Future<void> deleteEmergency(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    DemoData.emergencies.removeWhere((e) => e.id == id);
  }

  @override
  Future<List<BlacklistItem>> getBlacklist() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<BlacklistItem>.from(DemoData.blacklist);
  }

  @override
  Future<void> addBlacklist({
    required String phone,
    required String reason,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final item = BlacklistItem(
      id: DemoData.blacklist.length + 1,
      phone: phone,
      reason: reason,
      addedBy: 'admin',
      date: DateTime.now().toIso8601String().substring(0, 10),
    );
    DemoData.blacklist.add(item);
  }

  @override
  Future<void> deleteBlacklist(int id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    DemoData.blacklist.removeWhere((b) => b.id == id);
  }
}
