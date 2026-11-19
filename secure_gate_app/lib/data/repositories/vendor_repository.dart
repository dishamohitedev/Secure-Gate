import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/vendor.dart';

abstract class VendorRepository {
  Future<List<Vendor>> getVendors();
  Future<Vendor> addVendor({
    required String name,
    required String phone,
    required String category,
    String? badge,
  });
  Future<Vendor> rateVendor({
    required String id,
    required int stars,
    required String comment,
  });
  Future<void> verifyVendor(String id, bool verified);
  Future<void> removeVendor(String id);
}

class ApiVendorRepository implements VendorRepository {
  final ApiClient _client;
  final CacheStore _cache;

  ApiVendorRepository(this._client, this._cache);

  @override
  Future<List<Vendor>> getVendors() async {
    try {
      final res = await _client.get('/vendors');
      final data = res.data as Map<String, dynamic>;
      final list = (data['vendors'] as List? ?? [])
          .map((v) => Vendor.fromJson(v as Map<String, dynamic>))
          .toList();
      await _cache.putJson('vendors', data['vendors']);
      return list;
    } catch (_) {
      final cached = _cache.getJson('vendors');
      if (cached is List) {
        return cached
            .map((v) => Vendor.fromJson(v as Map<String, dynamic>))
            .toList();
      }
      rethrow;
    }
  }

  @override
  Future<Vendor> addVendor({
    required String name,
    required String phone,
    required String category,
    String? badge,
  }) async {
    final res = await _client.post(
      '/vendors',
      data: {
        'name': name,
        'phone': phone,
        'category': category,
        if (badge != null && badge.isNotEmpty) 'badge': badge,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return Vendor(
      id: data['id']?.toString() ?? '',
      name: name,
      phone: phone,
      category: category,
      badge: badge ?? '',
    );
  }

  @override
  Future<Vendor> rateVendor({
    required String id,
    required int stars,
    required String comment,
  }) async {
    final res = await _client.post(
      '/vendors/$id/rate',
      data: {
        'stars': stars,
        'comment': comment,
      },
    );
    final data = res.data as Map<String, dynamic>;
    return Vendor.fromJson(data['vendor'] as Map<String, dynamic>);
  }

  @override
  Future<void> verifyVendor(String id, bool verified) async {
    await _client.patch(
      '/vendors/$id/verify',
      data: {'verified': verified},
    );
  }

  @override
  Future<void> removeVendor(String id) async {
    await _client.delete('/vendors/$id');
  }
}
