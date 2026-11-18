class VendorReview {
  final String id;
  final String vendorId;
  final int stars;
  final String comment;
  final String? byUser;
  final String? byRole;
  final String createdAt;

  const VendorReview({
    required this.id,
    required this.vendorId,
    required this.stars,
    this.comment = '',
    this.byUser,
    this.byRole,
    required this.createdAt,
  });

  factory VendorReview.fromJson(Map<String, dynamic> json) {
    return VendorReview(
      id: (json['id'] ?? '').toString(),
      vendorId: (json['vendor_id'] ?? '').toString(),
      stars: json['stars'] is int
          ? json['stars'] as int
          : int.tryParse(json['stars'].toString()) ?? 5,
      comment: (json['comment'] ?? '').toString(),
      byUser: json['by_user']?.toString(),
      byRole: json['by_role']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vendor_id': vendorId,
      'stars': stars,
      'comment': comment,
      'by_user': byUser,
      'by_role': byRole,
      'created_at': createdAt,
    };
  }
}

class Vendor {
  final String id;
  final String name;
  final String phone;
  final String category;
  final String badge;
  final bool verified;
  final int visits;
  final List<int> ratings;
  final String lastSeen;
  final String notes;
  final List<VendorReview> reviews;

  const Vendor({
    required this.id,
    required this.name,
    required this.phone,
    required this.category,
    this.badge = '',
    this.verified = false,
    this.visits = 0,
    this.ratings = const [],
    this.lastSeen = '—',
    this.notes = '',
    this.reviews = const [],
  });

  double get averageRating {
    if (ratings.isEmpty) return 0.0;
    final sum = ratings.fold<int>(0, (prev, curr) => prev + curr);
    return sum / ratings.length;
  }

  factory Vendor.fromJson(Map<String, dynamic> json) {
    final rawRatings = json['ratings'];
    List<int> parsedRatings = [];
    if (rawRatings is List) {
      parsedRatings = rawRatings
          .map((e) => e is int ? e : int.tryParse(e.toString()) ?? 0)
          .where((e) => e > 0)
          .toList();
    }

    final rawReviews = json['reviews'];
    List<VendorReview> parsedReviews = [];
    if (rawReviews is List) {
      parsedReviews = rawReviews
          .whereType<Map<String, dynamic>>()
          .map((e) => VendorReview.fromJson(e))
          .toList();
    }

    final verifiedVal = json['verified'];
    final isVerified = verifiedVal == 1 ||
        verifiedVal == true ||
        verifiedVal.toString().toLowerCase() == 'true';

    return Vendor(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      badge: (json['badge'] ?? '').toString(),
      verified: isVerified,
      visits: json['visits'] is int
          ? json['visits'] as int
          : int.tryParse(json['visits'].toString()) ?? 0,
      ratings: parsedRatings,
      lastSeen: (json['last_seen'] ?? '—').toString(),
      notes: (json['notes'] ?? '').toString(),
      reviews: parsedReviews,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'category': category,
      'badge': badge,
      'verified': verified ? 1 : 0,
      'visits': visits,
      'ratings': ratings,
      'last_seen': lastSeen,
      'notes': notes,
      'reviews': reviews.map((r) => r.toJson()).toList(),
    };
  }

  Vendor copyWith({
    String? id,
    String? name,
    String? phone,
    String? category,
    String? badge,
    bool? verified,
    int? visits,
    List<int>? ratings,
    String? lastSeen,
    String? notes,
    List<VendorReview>? reviews,
  }) {
    return Vendor(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      category: category ?? this.category,
      badge: badge ?? this.badge,
      verified: verified ?? this.verified,
      visits: visits ?? this.visits,
      ratings: ratings ?? this.ratings,
      lastSeen: lastSeen ?? this.lastSeen,
      notes: notes ?? this.notes,
      reviews: reviews ?? this.reviews,
    );
  }
}
