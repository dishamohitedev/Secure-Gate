class SecurityAlert {
  final String type;
  final String severity;
  final String message;
  final String? phone;
  final List<String> flats;
  final int? count;

  const SecurityAlert({
    required this.type,
    required this.severity,
    required this.message,
    this.phone,
    this.flats = const [],
    this.count,
  });

  bool get isCritical => severity == 'critical';
  bool get isHigh => severity == 'high';
  bool get isMedium => severity == 'medium';

  factory SecurityAlert.fromJson(Map<String, dynamic> json) {
    final rawFlats = json['flats'];
    List<String> parsedFlats = [];
    if (rawFlats is List) {
      parsedFlats = rawFlats.map((e) => e.toString()).toList();
    }

    return SecurityAlert(
      type: (json['type'] ?? '').toString(),
      severity: (json['severity'] ?? 'medium').toString(),
      message: (json['message'] ?? '').toString(),
      phone: json['phone']?.toString(),
      flats: parsedFlats,
      count: json['count'] is int
          ? json['count'] as int
          : int.tryParse(json['count']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'severity': severity,
      'message': message,
      'phone': phone,
      'flats': flats,
      'count': count,
    };
  }
}
