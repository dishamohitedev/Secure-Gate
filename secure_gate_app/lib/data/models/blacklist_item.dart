class BlacklistItem {
  final int? id;
  final String phone;
  final String reason;
  final String? addedBy;
  final String? date;

  const BlacklistItem({
    this.id,
    required this.phone,
    this.reason = '',
    this.addedBy,
    this.date,
  });

  factory BlacklistItem.fromJson(Map<String, dynamic> json) {
    return BlacklistItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? ''),
      phone: (json['phone'] ?? '').toString(),
      reason: (json['reason'] ?? '').toString(),
      addedBy: json['added_by']?.toString(),
      date: json['date']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'reason': reason,
      'added_by': addedBy,
      'date': date,
    };
  }
}
