import 'package:lori/app/domain/models/report.dart';

abstract class ReportRepository {
  /// Get all reports for the current user
  Future<List<Report>> getUserReports();

  /// Get all reports
  Future<List<Report>> getAllReports();
  
  /// Get a specific report by ID
  Future<Report?> getReportById(String id);
  
  /// Submit a new report
  Future<Report> submitReport(Report report);
  
  /// Update an existing report
  Future<Report> updateReport(Report report);
  
  /// Delete a report
  Future<bool> deleteReport(String id);
  
  /// Get nearby reports based on location
  Future<List<Report>> getNearbyReports(double latitude, double longitude, double radiusInKm);
}
