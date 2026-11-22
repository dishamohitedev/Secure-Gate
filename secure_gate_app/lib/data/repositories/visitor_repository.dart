import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/visitor.dart';
import '../models/walkin_request.dart';

abstract class VisitorRepository {
  Future<List<Visitor>> getVisitors({String? search});
  Future<Map<String, dynamic>> addVisitor({
    required String name,
    required String phone,
    required String flat,
    required String purpose,
    String? preRegId,
  });
  Future<void> markLeftFlat(String vid);
  Future<void> rateVisitor({
    required String vid,
    required int stars,
    required String comment,
  });
  Future<void> confirmExit(String vid);

  Future<List<WalkinRequest>> getWalkinQueue();
  Future<WalkinRequest> addWalkinRequest({
    required String name,
    required String phone,
    required String flat,
    required String purpose,
  });
  Future<void> decideWalkin(String wid, String decision);
  Future<Map<String, dynamic>> grantWalkinEntry(String wid);
}

class ApiVisitorRepository implements VisitorRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiVisitorRepository(this._client, this._cache);

  @override
  Future<List<Visitor>> getVisitors({String? search}) async {
    try {
      final res = await _client.get(
        '/visitors',
        queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
        },
      );
      final data = res.data as Map<String, dynamic>;
      final list = (data['visitors'] as List? ?? [])
          .map((v) => Visitor.fromJson(v as Map<String, dynamic>))
          .toList();
      if (search == null || search.isEmpty) {
        await _cache.putJson('visitors', data['visitors']);
      }
      return list;
    } catch (_) {
      // Offline fallback
      final cached = _cache.getJson('visitors');
      if (cached is List) {
        var list = cached
            .map((v) => Visitor.fromJson(v as Map<String, dynamic>))
            .toList();
        if (search != null && search.isNotEmpty) {
          final s = search.toLowerCase();
          list = list
              .where((v) =>
                  v.name.toLowerCase().contains(s) ||
                  v.phone.contains(s) ||
                  v.flat.toLowerCase().contains(s) ||
                  v.purpose.toLowerCase().contains(s))
              .toList();
        }
        return list;
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> addVisitor({
    required String name,
    required String phone,
    required String flat,
    required String purpose,
    String? preRegId,
  }) async {
    final res = await _client.post(
      '/visitors',
      data: {
        'name': name,
        'phone': phone,
        'flat': flat,
        'purpose': purpose,
        if (preRegId != null && preRegId.isNotEmpty) 'pre_reg_id': preRegId,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return {
      'visitor': Visitor.fromJson(data['visitor'] as Map<String, dynamic>),
      'otp': data['otp']?.toString() ?? '',
    };
  }

  @override
  Future<void> markLeftFlat(String vid) async {
    await _client.patch('/visitors/$vid/left-flat');
  }

  @override
  Future<void> rateVisitor({
    required String vid,
    required int stars,
    required String comment,
  }) async {
    await _client.post(
      '/visitors/$vid/rate',
      data: {
        'stars': stars,
        'comment': comment,
      },
    );
  }

  @override
  Future<void> confirmExit(String vid) async {
    await _client.patch('/visitors/$vid/exit');
  }

  @override
  Future<List<WalkinRequest>> getWalkinQueue() async {
    try {
      final res = await _client.get('/walkin-queue');
      final data = res.data as Map<String, dynamic>;
      final list = (data['queue'] as List? ?? [])
          .map((q) => WalkinRequest.fromJson(q as Map<String, dynamic>))
          .toList();
      await _cache.putJson('walkin_queue', data['queue']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('walkin_queue');
      if (cached is List) {
        return cached
            .map((q) => WalkinRequest.fromJson(q as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<WalkinRequest> addWalkinRequest({
    required String name,
    required String phone,
    required String flat,
    required String purpose,
  }) async {
    final res = await _client.post(
      '/walkin-queue',
      data: {
        'name': name,
        'phone': phone,
        'flat': flat,
        'purpose': purpose,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return WalkinRequest(
      id: data['id']?.toString() ?? '',
      name: name,
      phone: phone,
      flat: flat,
      purpose: purpose,
      status: 'waiting',
      time: data['time']?.toString() ?? DateTime.now().toIso8601String(),
    );
  }

  @override
  Future<void> decideWalkin(String wid, String decision) async {
    await _client.patch(
      '/walkin-queue/$wid/decide',
      data: {'decision': decision},
    );
  }

  @override
  Future<Map<String, dynamic>> grantWalkinEntry(String wid) async {
    final res = await _client.post('/walkin-queue/$wid/grant');
    return res.data as Map<String, dynamic>;
  }
}
