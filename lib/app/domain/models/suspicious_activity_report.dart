import 'package:google_maps_flutter/google_maps_flutter.dart';

class SuspiciousActivityReport {
  final String id;
  final DateTime timestamp;
  final LatLng location;
  final String userId;
  final String activityType;
  final String reportDetails;

  SuspiciousActivityReport({
    required this.id,
    required this.timestamp,
    required this.location,
    required this.userId,
    required this.activityType,
    required this.reportDetails,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'latitude': location.latitude,
        'longitude': location.longitude,
        'userId': userId,
        'activityType': activityType,
        'reportDetails': reportDetails,
      };

  factory SuspiciousActivityReport.fromJson(Map<String, dynamic> json) =>
      SuspiciousActivityReport(
        id: json['id'],
        timestamp: DateTime.parse(json['timestamp']),
        location: LatLng(json['latitude'], json['longitude']),
        userId: json['userId'],
        activityType: json['activityType'],
        reportDetails: json['reportDetails'],
      );
}
