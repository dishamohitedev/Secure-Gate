class SecurityAlert {
  final String? id;
  final String type;
  final String severity;
  final String message;
  final String? phone;
  final List<String> flats;
  final int? count;
  final String? time;
  final int? lockerId;

  const SecurityAlert({
    this.id,
    required this.type,
    required this.severity,
    required this.message,
    this.phone,
    this.flats = const [],
    this.count,
    this.time,
    this.lockerId,
  });

  String get alertKey => id ?? '${type}_${phone ?? message}';

  bool get isCritical => severity == 'critical';
  bool get isHigh => severity == 'high';
  bool get isMedium => severity == 'medium';

  int get severityWeight {
    switch (severity.toLowerCase()) {
      case 'critical':
        return 3;
      case 'high':
        return 2;
      case 'medium':
        return 1;
      default:
        return 0;
    }
  }

  static int compareSeverity(SecurityAlert a, SecurityAlert b) =>
      b.severityWeight.compareTo(a.severityWeight);

  factory SecurityAlert.fromJson(Map<String, dynamic> json) {
    final rawFlats = json['flats'];
    List<String> parsedFlats = [];
    if (rawFlats is List) {
      parsedFlats = rawFlats.map((e) => e.toString()).toList();
    }

    return SecurityAlert(
      id: json['id']?.toString(),
      type: (json['type'] ?? '').toString(),
      severity: (json['severity'] ?? 'medium').toString(),
      message: (json['message'] ?? '').toString(),
      phone: json['phone']?.toString(),
      flats: parsedFlats,
      count: json['count'] is int
          ? json['count'] as int
          : int.tryParse(json['count']?.toString() ?? ''),
      time: json['time']?.toString(),
      lockerId: json['locker_id'] is int
          ? json['locker_id'] as int
          : int.tryParse(json['locker_id']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'type': type,
      'severity': severity,
      'message': message,
      'phone': phone,
      'flats': flats,
      'count': count,
      if (time != null) 'time': time,
      if (lockerId != null) 'locker_id': lockerId,
    };
  }
}
