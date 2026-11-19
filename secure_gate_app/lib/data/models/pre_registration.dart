class PreRegistration {
  final String id;
  final String name;
  final String phone;
  final String flat;
  final String date;
  final String time;
  final String purpose;
  final String otp;
  final String status; // 'pending', 'used'
  final String? createdBy;
  final String? createdAt;

  const PreRegistration({
    required this.id,
    required this.name,
    required this.phone,
    required this.flat,
    required this.date,
    required this.time,
    this.purpose = '',
    required this.otp,
    this.status = 'pending',
    this.createdBy,
    this.createdAt,
  });

  bool get isPending => status == 'pending';
  bool get isUsed => status == 'used';

  DateTime? get expectedDateTime {
    try {
      final parts = date.split('-');
      final timeParts = time.split(':');
      if (parts.length == 3 && timeParts.length >= 2) {
        return DateTime(
          int.parse(parts[0]),
          int.parse(parts[1]),
          int.parse(parts[2]),
          int.parse(timeParts[0]),
          int.parse(timeParts[1]),
        );
      }
    } catch (_) {}
    return null;
  }

  bool get isExpired {
    if (!isPending) return false;
    final dt = expectedDateTime;
    if (dt == null) return false;
    return DateTime.now().isAfter(dt.add(const Duration(hours: 2)));
  }

  factory PreRegistration.fromJson(Map<String, dynamic> json) {
    return PreRegistration(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      flat: (json['flat'] ?? '').toString(),
      date: (json['date'] ?? '').toString(),
      time: (json['time'] ?? '').toString(),
      purpose: (json['purpose'] ?? '').toString(),
      otp: (json['otp'] ?? '').toString(),
      status: (json['status'] ?? 'pending').toString(),
      createdBy: json['created_by']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'flat': flat,
      'date': date,
      'time': time,
      'purpose': purpose,
      'otp': otp,
      'status': status,
      'created_by': createdBy,
      'created_at': createdAt,
    };
  }

  PreRegistration copyWith({
    String? id,
    String? name,
    String? phone,
    String? flat,
    String? date,
    String? time,
    String? purpose,
    String? otp,
    String? status,
    String? createdBy,
    String? createdAt,
  }) {
    return PreRegistration(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      flat: flat ?? this.flat,
      date: date ?? this.date,
      time: time ?? this.time,
      purpose: purpose ?? this.purpose,
      otp: otp ?? this.otp,
      status: status ?? this.status,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
