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
  });

  bool get isActive => status == 'active';
  bool get hasLeftFlat => leftFlatTime != null && leftFlatTime!.isNotEmpty;
  bool get hasExited => exitTime != null && exitTime!.isNotEmpty;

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
    );
  }
}
