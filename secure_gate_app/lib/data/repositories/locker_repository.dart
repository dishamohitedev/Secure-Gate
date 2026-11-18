import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/locker.dart';
import '../demo/demo_data.dart';

abstract class LockerRepository {
  Future<List<Locker>> getLockers();
  Future<String> assignLocker(int id, String resident);
  Future<void> releaseLocker(int id);
}

class ApiLockerRepository implements LockerRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiLockerRepository(this._client, this._cache);

  @override
  Future<List<Locker>> getLockers() async {
    try {
      final res = await _client.get('/lockers');
      final data = res.data as Map<String, dynamic>;
      final list = (data['lockers'] as List? ?? [])
          .map((l) => Locker.fromJson(l as Map<String, dynamic>))
          .toList();
      await _cache.putJson('lockers', data['lockers']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('lockers');
      if (cached is List) {
        return cached
            .map((l) => Locker.fromJson(l as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<String> assignLocker(int id, String resident) async {
    final res = await _client.post(
      '/lockers/$id/assign',
      data: {'resident': resident},
    );
    final data = res.data as Map<String, dynamic>;
    return data['code']?.toString() ?? '';
  }

  @override
  Future<void> releaseLocker(int id) async {
    await _client.post('/lockers/$id/release');
  }
}

class DemoLockerRepository implements LockerRepository {
  @override
  Future<List<Locker>> getLockers() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<Locker>.from(DemoData.lockers);
  }

  @override
  Future<String> assignLocker(int id, String resident) async {
    await Future.delayed(const Duration(milliseconds: 200));
    const code = '7788';
    final idx = DemoData.lockers.indexWhere((l) => l.id == id);
    if (idx != -1) {
      DemoData.lockers[idx] = Locker(
        id: id,
        status: 'occupied',
        resident: resident,
        code: code,
      );
    }
    return code;
  }

  @override
  Future<void> releaseLocker(int id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = DemoData.lockers.indexWhere((l) => l.id == id);
    if (idx != -1) {
      DemoData.lockers[idx] = Locker(
        id: id,
        status: 'available',
      );
    }
  }
}
