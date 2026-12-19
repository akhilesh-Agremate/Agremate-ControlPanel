class AccountModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String role;
  final DateTime? createdAt;
  final String? profilePictureUrl;
  const AccountModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.createdAt,
    this.profilePictureUrl,
  });

  factory AccountModel.fromJson(Map<String, dynamic> json) {
    String pick(List<String> keys) {
      for (final k in keys) {
        final v = json[k];
        if (v != null && v.toString().trim().isNotEmpty) return v.toString().trim();
      }
      return '';
    }

    String? picture() {
      final raw = json['profilePictureUrl'] ??
          json['profileImageUrl'] ??
          json['profilePhotoUrl'];
      final value = (raw ?? '').toString().trim();
      if (value.isEmpty || value.toLowerCase() == 'null') return null;
      return value;
    }

    final created = pick(['createdAt', 'createdDate', 'joinedAt']);
    return AccountModel(
      id: pick(['id', 'userId']),
      name: pick(['name', 'fullName']),
      email: pick(['email']),
      phone: pick(['phone', 'phoneNumber']),
      role: pick(['role']),
      createdAt: created.isEmpty ? null : DateTime.tryParse(created),
      profilePictureUrl: picture(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'role': role,
    'createdAt': createdAt?.toIso8601String(),
  };

  AccountModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? role,
    DateTime? createdAt,
    String? profilePictureUrl,
  }) {
    return AccountModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      createdAt: createdAt ?? this.createdAt,
      profilePictureUrl: profilePictureUrl ?? this.profilePictureUrl,
    );
  }
}