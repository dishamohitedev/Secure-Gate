class TrustedPhone {
  final int? id;
  final String phone;
  final String flat;
  final String? confirmedBy;
  final String? confirmedAt;

  const TrustedPhone({
    this.id,
    required this.phone,
    required this.flat,
    this.confirmedBy,
    this.confirmedAt,
  });

  factory TrustedPhone.fromJson(Map<String, dynamic> json) {
    return TrustedPhone(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      phone: (json['phone'] ?? '').toString(),
      flat: (json['flat'] ?? '').toString(),
      confirmedBy: json['confirmed_by']?.toString(),
      confirmedAt: json['confirmed_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'flat': flat,
      'confirmed_by': confirmedBy,
      'confirmed_at': confirmedAt,
    };
  }
}
