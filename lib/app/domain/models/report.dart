import 'dart:convert';

import 'package:flutter/foundation.dart';

enum ReportType {
  suspicious,
  emergency
}

enum ReportStatus {
  pending,
  inProgress,
  resolved
}

class Report {
  final String id;
  final ReportType type;
  final String title;
  final String description;
  final String location;
  final DateTime timestamp;
  final ReportStatus status;
  final List<String> categories;
  final Map<String, dynamic>? additionalDetails;
  final double? incidentLatitude;
  final double? incidentLongitude;
  final String? personInvolved;
  final String? reportTo;

  const Report({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.location,
    required this.timestamp,
    required this.status,
    required this.categories,
    this.additionalDetails,
    this.incidentLatitude,
    this.incidentLongitude,
    this.personInvolved,
    this.reportTo,
  });

  // Convert Report to Map for storage
  Map<String, dynamic> toJson() {
    final Map<String, dynamic> details =
        additionalDetails != null ? Map.from(additionalDetails!) : {};
    // We store incident lat/lng as top-level properties on the Report model,
    // but they are nested in the JSON for serialization.
    details['incident_latitude'] = incidentLatitude;
    details['incident_longitude'] = incidentLongitude;

    return {
      'id': id,
      'type': type.toString(),
      'title': title,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'status': status.toString(),
      'categories': categories,
      'additional_details': details,
      'person_involved': personInvolved,
      'report_to': reportTo,
    };
  }

  // Create Report from Map
  factory Report.fromJson(Map<String, dynamic> json) {
    final rawDetails = json['additional_details'];
    Map<String, dynamic>? additionalDetails;

    if (rawDetails is Map<String, dynamic>) {
      additionalDetails = rawDetails;
    } else if (rawDetails is String) {
      try {
        additionalDetails = jsonDecode(rawDetails) as Map<String, dynamic>;
      } catch (e) {
        debugPrint('Failed to decode additional_details string: $e');
        additionalDetails = null;
      }
    }
    double? incidentLat;
    double? incidentLng;

    if (additionalDetails != null) {
      incidentLat = (additionalDetails['incident_latitude'] as num?)?.toDouble();
      incidentLng = (additionalDetails['incident_longitude'] as num?)?.toDouble();
    }

    return Report(
      id: json['id'],
      type: ReportType.values.firstWhere(
        (e) => e.toString() == json['type'],
        orElse: () => ReportType.suspicious,
      ),
      title: json['title'],
      description: json['description'],
      location: json['location'],
      timestamp: DateTime.parse(json['timestamp']),
      status: ReportStatus.values.firstWhere(
        (e) => e.toString() == json['status'],
        orElse: () => ReportStatus.pending,
      ),
      categories: List<String>.from(json['categories']),
      additionalDetails: additionalDetails,
      incidentLatitude: incidentLat ?? 0.0,
      incidentLongitude: incidentLng ?? 0.0,
      personInvolved: json['person_involved'],
      reportTo: json['report_to'],
    );
  }
}
