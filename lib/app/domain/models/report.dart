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
  });

  // Convert Report to Map for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toString(),
      'title': title,
      'description': description,
      'location': location,
      'timestamp': timestamp.toIso8601String(),
      'status': status.toString(),
      'categories': categories,
      'additionalDetails': additionalDetails,
    };
  }

  // Create Report from Map
  factory Report.fromJson(Map<String, dynamic> json) {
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
      additionalDetails: json['additionalDetails'],
    );
  }
}
