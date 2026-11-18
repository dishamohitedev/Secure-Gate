class User {
  final String username;
  final String role; // 'guard', 'resident', 'admin'
  final String name;
  final String flat;
  final String society;
  final String? token;

  const User({
    required this.username,
    required this.role,
    this.name = '',
    this.flat = '',
    this.society = 'Green Valley',
    this.token,
  });

  bool get isGuard => role == 'guard';
  bool get isResident => role == 'resident';
  bool get isAdmin => role == 'admin';

  factory User.fromJson(Map<String, dynamic> json, {String? token}) {
    return User(
      username: (json['username'] ?? '').toString(),
      role: (json['role'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      flat: (json['flat'] ?? '').toString(),
      society: (json['society'] ?? 'Green Valley').toString(),
      token: token ?? json['token']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'role': role,
      'name': name,
      'flat': flat,
      'society': society,
      if (token != null) 'token': token,
    };
  }

  User copyWith({
    String? username,
    String? role,
    String? name,
    String? flat,
    String? society,
    String? token,
  }) {
    return User(
      username: username ?? this.username,
      role: role ?? this.role,
      name: name ?? this.name,
      flat: flat ?? this.flat,
      society: society ?? this.society,
      token: token ?? this.token,
    );
  }
}
