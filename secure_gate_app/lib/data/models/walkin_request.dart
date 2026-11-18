class WalkinRequest {
  final String id;
  final String name;
  final String phone;
  final String flat;
  final String purpose;
  final String status; // 'waiting', 'approved', 'denied', 'entered'
  final String time;
  final String? addedBy;
  final String? visitorId;

  const WalkinRequest({
    required this.id,
    required this.name,
    required this.phone,
    required this.flat,
    this.purpose = '',
    this.status = 'waiting',
    required this.time,
    this.addedBy,
    this.visitorId,
  });

  bool get isWaiting => status == 'waiting';
  bool get isApproved => status == 'approved';
  bool get isDenied => status == 'denied';
  bool get isEntered => status == 'entered';

  factory WalkinRequest.fromJson(Map<String, dynamic> json) {
    return WalkinRequest(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      flat: (json['flat'] ?? '').toString(),
      purpose: (json['purpose'] ?? '').toString(),
      status: (json['status'] ?? 'waiting').toString(),
      time: (json['time'] ?? '').toString(),
      addedBy: json['added_by']?.toString(),
      visitorId: json['visitor_id']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'flat': flat,
      'purpose': purpose,
      'status': status,
      'time': time,
      'added_by': addedBy,
      'visitor_id': visitorId,
    };
  }

  WalkinRequest copyWith({
    String? id,
    String? name,
    String? phone,
    String? flat,
    String? purpose,
    String? status,
    String? time,
    String? addedBy,
    String? visitorId,
  }) {
    return WalkinRequest(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      flat: flat ?? this.flat,
      purpose: purpose ?? this.purpose,
      status: status ?? this.status,
      time: time ?? this.time,
      addedBy: addedBy ?? this.addedBy,
      visitorId: visitorId ?? this.visitorId,
    );
  }
}
