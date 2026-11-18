import '../../core/network/api_client.dart';
import '../../core/storage/cache_store.dart';
import '../models/vendor.dart';
import '../demo/demo_data.dart';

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

class DemoVendorRepository implements VendorRepository {
  @override
  Future<List<Vendor>> getVendors() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return List<Vendor>.from(DemoData.vendors);
  }

  @override
  Future<Vendor> addVendor({
    required String name,
    required String phone,
    required String category,
    String? badge,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final vid = 'vnd${DateTime.now().millisecondsSinceEpoch % 10000}';
    final v = Vendor(
      id: vid,
      name: name,
      phone: phone,
      category: category,
      badge: badge ?? 'VND-099',
      verified: false,
    );
    DemoData.vendors.add(v);
    return v;
  }

  @override
  Future<Vendor> rateVendor({
    required String id,
    required int stars,
    required String comment,
  }) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = DemoData.vendors.indexWhere((v) => v.id == id);
    if (idx != -1) {
      final old = DemoData.vendors[idx];
      final newRatings = List<int>.from(old.ratings)..add(stars);
      final newReviews = List<VendorReview>.from(old.reviews)
        ..insert(
            0,
            VendorReview(
              id: 'vr${DateTime.now().millisecondsSinceEpoch}',
              vendorId: id,
              stars: stars,
              comment: comment,
              createdAt: DateTime.now().toIso8601String(),
            ));
      final updated = old.copyWith(
        ratings: newRatings,
        reviews: newReviews,
        visits: old.visits + 1,
      );
      DemoData.vendors[idx] = updated;
      return updated;
    }
    throw Exception('Vendor not found');
  }

  @override
  Future<void> verifyVendor(String id, bool verified) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final idx = DemoData.vendors.indexWhere((v) => v.id == id);
    if (idx != -1) {
      DemoData.vendors[idx] =
          DemoData.vendors[idx].copyWith(verified: verified);
    }
  }

  @override
  Future<void> removeVendor(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    DemoData.vendors.removeWhere((v) => v.id == id);
  }
}
