import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/domain/repositories/report_repository.dart';
import 'package:lori/app/data/services/api_service.dart';
import 'package:lori/app/data/services/local_storage_service.dart';

class ReportRepositoryImpl implements ReportRepository {
  final ApiService _apiService;
  final LocalStorageService _localStorageService;

  ReportRepositoryImpl(this._apiService, this._localStorageService);

  @override
  Future<List<Report>> getUserReports() async {
    try {
      // Try to get reports from API first
      final reports = await _apiService.getUserReports();
      // Cache reports locally
      await _localStorageService.cacheReports(reports);
      return reports;
    } catch (e) {
      // If API fails, try to get cached reports
      return await _localStorageService.getCachedReports();
    }
  }

  @override
  Future<Report?> getReportById(String id) async {
    try {
      // Try to get report from API first
      final report = await _apiService.getReportById(id);
      return report;
    } catch (e) {
      // If API fails, try to get cached report
      return await _localStorageService.getCachedReportById(id);
    }
  }

  @override
  Future<Report> submitReport(Report report) async {
    try {
      // Try to submit report to API
      final submittedReport = await _apiService.submitReport(report);
      // Cache the submitted report
      await _localStorageService.cacheReport(submittedReport);
      return submittedReport;
    } catch (e) {
      // If API fails, store report locally for later sync
      await _localStorageService.queueReportForSync(report);
      // Return the original report with a temporary ID
      return report;
    }
  }

  @override
  Future<Report> updateReport(Report report) async {
    try {
      // Try to update report via API
      final updatedReport = await _apiService.updateReport(report);
      // Update cached report
      await _localStorageService.cacheReport(updatedReport);
      return updatedReport;
    } catch (e) {
      // If API fails, queue update for later sync
      await _localStorageService.queueReportUpdateForSync(report);
      return report;
    }
  }

  @override
  Future<bool> deleteReport(String id) async {
    try {
      // Try to delete report via API
      final success = await _apiService.deleteReport(id);
      if (success) {
        // Remove from cache if API delete was successful
        await _localStorageService.removeCachedReport(id);
      }
      return success;
    } catch (e) {
      // If API fails, queue deletion for later sync
      await _localStorageService.queueReportDeletionForSync(id);
      return true; // Optimistically return true
    }
  }

  @override
  @override
  Future<List<Report>> getAllReports() async {
    try {
      // For now, this assumes an `getAllReports` method exists in your ApiService.
      // If not, this would need to be created.
      final reports = await _apiService.getAllReports();
      await _localStorageService.cacheReports(reports);
      return reports;
    } catch (e) {
      return await _localStorageService.getCachedReports();
    }
  }

  @override
  Future<List<Report>> getNearbyReports(double latitude, double longitude, double radiusInKm) async {
    try {
      // Try to get nearby reports from API
      final reports = await _apiService.getNearbyReports(latitude, longitude, radiusInKm);
      // Cache reports locally
      await _localStorageService.cacheReports(reports);
      return reports;
    } catch (e) {
      // If API fails, try to get cached reports within the area
      return await _localStorageService.getCachedReportsNearby(latitude, longitude, radiusInKm);
    }
  }
}
