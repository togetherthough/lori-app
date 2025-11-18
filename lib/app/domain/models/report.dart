

enum ReportType {
  pothole,
  street_light_outage,
  broken_pavement,
  road_safety_hazard,
  suspicious,
  emergency
}

enum ReportStatus {
  submitted,
  in_progress,
  resolved,
  rejected,
  pending // Keep pending as a default/fallback
}

class Report {
  final String id;
  final ReportType type;

  final String description;
  final String location;
  final DateTime timestamp;
  final ReportStatus status;
  final List<String> categories;

  final double incidentLatitude;
  final double incidentLongitude;
  final double filingLatitude;
  final double filingLongitude;

  final String? personInvolved;
  final String? reportTo;
  final DateTime? event_timestamp;
  final String? userId;

  const Report({
    required this.id,
    required this.type,
    required this.description,
    required this.location,
    required this.timestamp,
    required this.status,
    required this.categories,
    required this.incidentLatitude,
    required this.incidentLongitude,
    required this.filingLatitude,
    required this.filingLongitude,
    this.personInvolved,
    this.reportTo,
    this.event_timestamp,
    this.userId,
  });

  // Convert Report to Map for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString().split('.').last,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'status': status.toString().split('.').last,
      'categories': categories,
      'incident_location': 'POINT($incidentLongitude $incidentLatitude)',
      'filing_location': 'POINT($filingLongitude $filingLatitude)',
      'person_involved': personInvolved,
      'report_to': reportTo,
      'event_timestamp': event_timestamp?.toIso8601String(),
      'user_id': userId,
    };
  }

  // Create Report from Map
  factory Report.fromJson(Map<String, dynamic> json) {
    // Helper to parse PostGIS point format: 'POINT(lng lat)'
    (double, double) _parsePoint(String? pointString) {
      if (pointString == null) return (0.0, 0.0);
      final stripped = pointString.replaceAll('POINT(', '').replaceAll(')', '');
      final parts = stripped.split(' ');
      if (parts.length != 2) return (0.0, 0.0);
      return (double.tryParse(parts[1]) ?? 0.0,
          double.tryParse(parts[0]) ?? 0.0); // lat, lng
    }

    final incidentPoint = _parsePoint(json['incident_location']);
    final filingPoint = _parsePoint(json['filing_location']);

    return Report(
      id: json['id'],
      type: ReportType.values.firstWhere(
        (e) => e.toString().split('.').last == json['type'],
        orElse: () => ReportType.suspicious,
      ),
      description: json['description'],
      location: json['location'] ?? '',
      timestamp: DateTime.parse(json['timestamp']),
      status: ReportStatus.values.firstWhere(
        (e) => e.toString().split('.').last == json['status'],
        orElse: () => ReportStatus.pending,
      ),
      categories: List<String>.from(json['categories']),
      incidentLatitude: incidentPoint.$1,
      incidentLongitude: incidentPoint.$2,
      filingLatitude: filingPoint.$1,
      filingLongitude: filingPoint.$2,
      personInvolved: json['person_involved'],
      reportTo: json['report_to'],
      event_timestamp: json['event_timestamp'] != null
          ? DateTime.parse(json['event_timestamp'])
          : null,
      userId: json['user_id'],
    );
  }
}
