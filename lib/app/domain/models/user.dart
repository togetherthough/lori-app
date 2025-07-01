class User {
  final String id;
  final String name;
  final String email;
  final bool isVerified;
  final String? profileImageUrl;
  final List<String> monitoredAreas;
  final Map<String, bool> notificationSettings;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.isVerified,
    this.profileImageUrl,
    required this.monitoredAreas,
    required this.notificationSettings,
  });

  // Convert User to Map for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'isVerified': isVerified,
      'profileImageUrl': profileImageUrl,
      'monitoredAreas': monitoredAreas,
      'notificationSettings': notificationSettings,
    };
  }

  // Create User from Map
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      name: json['name'],
      email: json['email'],
      isVerified: json['isVerified'],
      profileImageUrl: json['profileImageUrl'],
      monitoredAreas: List<String>.from(json['monitoredAreas']),
      notificationSettings: Map<String, bool>.from(json['notificationSettings']),
    );
  }

  // Create a copy of User with modified fields
  User copyWith({
    String? id,
    String? name,
    String? email,
    bool? isVerified,
    String? profileImageUrl,
    List<String>? monitoredAreas,
    Map<String, bool>? notificationSettings,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      isVerified: isVerified ?? this.isVerified,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      monitoredAreas: monitoredAreas ?? this.monitoredAreas,
      notificationSettings: notificationSettings ?? this.notificationSettings,
    );
  }
}
