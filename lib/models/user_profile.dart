class UserProfile {
  final String name;
  final String email;
  final String bio;
  final DateTime createdAt;

  const UserProfile({
    required this.name,
    required this.email,
    required this.bio,
    required this.createdAt,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'))
      ..removeWhere((part) => part.isEmpty);
    if (parts.isEmpty) return '?';
    final first = parts.first[0];
    final last = parts.length > 1 ? parts.last[0] : '';
    return (first + last).toUpperCase();
  }

  UserProfile copyWith({String? name, String? bio}) {
    return UserProfile(
      name: name ?? this.name,
      email: email,
      bio: bio ?? this.bio,
      createdAt: createdAt,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'bio': bio,
    'createdAt': createdAt.toIso8601String(),
  };
}