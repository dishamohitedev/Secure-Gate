enum VisitorStatus { inside, leftFlat, exited }

class Visitor {
  final String id;
  final String name;
  final String phone;
  final String flat;
  final String purpose;
  final String entryTime;
  final String? leftFlatTime;
  final String? exitTime;
  final String status; // 'active', 'exited'
  final String? otp;
  final String? addedBy;
  final int? rating;
  final String? ratedAt;
  final bool? _isVendorExplicit;

  const Visitor({
    required this.id,
    required this.name,
    required this.phone,
    required this.flat,
    this.purpose = '',
    required this.entryTime,
    this.leftFlatTime,
    this.exitTime,
    this.status = 'active',
    this.otp,
    this.addedBy,
    this.rating,
    this.ratedAt,
    bool? isVendor,
  }) : _isVendorExplicit = isVendor;

  bool get isActive => status == 'active';
  bool get hasLeftFlat => leftFlatTime != null && leftFlatTime!.isNotEmpty;
  bool get hasExited => exitTime != null && exitTime!.isNotEmpty;
  bool get isRated => rating != null && rating! > 0;

  bool get isVendor {
    if (_isVendorExplicit != null) return _isVendorExplicit!;
    final n = name.toLowerCase();
    final p = purpose.toLowerCase();
    return n.contains('[vendor]') ||
        n.contains('vnd-') ||
        p.startsWith('service:') ||
        p.contains('vendor');
  }

  VisitorStatus get visitorStatus => (status == 'exited' || hasExited)
      ? VisitorStatus.exited
      : hasLeftFlat
          ? VisitorStatus.leftFlat
          : VisitorStatus.inside;

  factory Visitor.fromJson(Map<String, dynamic> json) {
    return Visitor(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      flat: (json['flat'] ?? '').toString(),
      purpose: (json['purpose'] ?? '').toString(),
      entryTime: (json['entry_time'] ?? '').toString(),
      leftFlatTime: json['left_flat_time']?.toString(),
      exitTime: json['exit_time']?.toString(),
      status: (json['status'] ?? 'active').toString(),
      otp: json['otp']?.toString(),
      addedBy: json['added_by']?.toString(),
      rating: json['rating'] is int
          ? json['rating'] as int
          : int.tryParse(json['rating']?.toString() ?? ''),
      ratedAt: json['rated_at']?.toString(),
      isVendor: json['is_vendor'] is bool
          ? json['is_vendor'] as bool
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'flat': flat,
      'purpose': purpose,
      'entry_time': entryTime,
      'left_flat_time': leftFlatTime,
      'exit_time': exitTime,
      'status': status,
      'otp': otp,
      'added_by': addedBy,
      'rating': rating,
      'rated_at': ratedAt,
      'is_vendor': isVendor,
    };
  }

  Visitor copyWith({
    String? id,
    String? name,
    String? phone,
    String? flat,
    String? purpose,
    String? entryTime,
    String? leftFlatTime,
    String? exitTime,
    String? status,
    String? otp,
    String? addedBy,
    int? rating,
    String? ratedAt,
    bool? isVendor,
  }) {
    return Visitor(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      flat: flat ?? this.flat,
      purpose: purpose ?? this.purpose,
      entryTime: entryTime ?? this.entryTime,
      leftFlatTime: leftFlatTime ?? this.leftFlatTime,
      exitTime: exitTime ?? this.exitTime,
      status: status ?? this.status,
      otp: otp ?? this.otp,
      addedBy: addedBy ?? this.addedBy,
      rating: rating ?? this.rating,
      ratedAt: ratedAt ?? this.ratedAt,
      isVendor: isVendor ?? this.isVendor,
    );
  }
}
