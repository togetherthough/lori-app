import 'dart:convert';

/// Model representing a push / in-app notification that has been delivered to
/// the user and persisted locally so it can be displayed inside the UI.
class UserNotification {
  final String id; // Usually the FCM messageId or generated uuid
  final String title;
  final String body;
  final Map<String, dynamic>? data;
  final DateTime timestamp;

  UserNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.data,
  });

  factory UserNotification.fromJson(Map<String, dynamic> json) {
    return UserNotification(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      body: json['body'] as String? ?? '',
      timestamp: DateTime.parse(json['timestamp'] as String),
      data: json['data'] != null
          ? Map<String, dynamic>.from(jsonDecode(json['data'] as String))
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        if (data != null) 'data': jsonEncode(data),
      };
}
