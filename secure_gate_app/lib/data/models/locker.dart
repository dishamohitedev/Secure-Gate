class Locker {
  final int id;
  final String status; // 'available', 'occupied'
  final String? resident;
  final String? code;

  const Locker({
    required this.id,
    this.status = 'available',
    this.resident,
    this.code,
  });

  bool get isAvailable => status == 'available';
  bool get isOccupied => status == 'occupied';

  factory Locker.fromJson(Map<String, dynamic> json) {
    return Locker(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id'].toString()) ?? 0,
      status: (json['status'] ?? 'available').toString(),
      resident: json['resident']?.toString(),
      code: json['code']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'status': status,
      'resident': resident,
      'code': code,
    };
  }

  Locker copyWith({
    int? id,
    String? status,
    String? resident,
    String? code,
  }) {
    return Locker(
      id: id ?? this.id,
      status: status ?? this.status,
      resident: resident ?? this.resident,
      code: code ?? this.code,
    );
  }
}
