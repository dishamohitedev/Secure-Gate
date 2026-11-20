class Emergency {
  final String id;
  final String type; // 'security', 'fire', 'medical', 'gas_leak', 'electrical', 'other'
  final String description;
  final String? triggeredBy;
  final String? triggeredName;
  final String? triggeredFlat;
  final String? role;
  final String time;

  const Emergency({
    required this.id,
    this.type = 'other',
    this.description = '',
    this.triggeredBy,
    this.triggeredName,
    this.triggeredFlat,
    this.role,
    required this.time,
  });

  factory Emergency.fromJson(Map<String, dynamic> json) {
    return Emergency(
      id: (json['id'] ?? '').toString(),
      type: (json['type'] ?? 'other').toString(),
      description: (json['description'] ?? '').toString(),
      triggeredBy: json['triggered_by']?.toString(),
      triggeredName: json['triggered_name']?.toString(),
      triggeredFlat: json['triggered_flat']?.toString(),
      role: json['role']?.toString(),
      time: (json['time'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type,
      'description': description,
      'triggered_by': triggeredBy,
      'triggered_name': triggeredName,
      'triggered_flat': triggeredFlat,
      'role': role,
      'time': time,
    };
  }
}
