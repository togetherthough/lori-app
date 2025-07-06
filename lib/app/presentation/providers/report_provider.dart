import 'package:flutter/material.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/domain/repositories/report_repository.dart';

/// Provider for handling report state
class ReportProvider with ChangeNotifier {
  final ReportRepository _reportRepository;
  
  List<Report> _userReports = [];
  List<Report> _nearbyReports = [];
  bool _isLoading = false;
  String? _error;
  
  ReportProvider(this._reportRepository);
  
  List<Report> get userReports => _userReports;
  List<Report> get nearbyReports => _nearbyReports;
  List<Report> _allReports = [];
  List<Report> get allReports => _allReports;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  /// Load user reports
  Future<void> loadUserReports() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _userReports = await _reportRepository.getUserReports();
      _error = null;
    } catch (e) {
      _error = 'Failed to load reports: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Load nearby reports based on location
  Future<void> loadNearbyReports(double latitude, double longitude, {double radiusInKm = 5.0}) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _nearbyReports = await _reportRepository.getNearbyReports(latitude, longitude, radiusInKm);
      _error = null;
    } catch (e) {
      _error = 'Failed to load nearby reports: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Submit a new report
  Future<void> loadAllReports() async {
    _isLoading = true;
    notifyListeners();

    debugPrint('[ReportProvider] Loading all reports...');

    try {
      _allReports = await _reportRepository.getAllReports();
      _error = null;
      debugPrint('[ReportProvider] Successfully loaded ${_allReports.length} reports.');
    } catch (e, stackTrace) {
      _error = 'Failed to load all reports: ${e.toString()}';
      debugPrint('[ReportProvider] ERROR: $_error');
      debugPrint(stackTrace.toString());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<Report?> submitReport(Report report) async {
    _isLoading = true;
    _error = null; // Reset error at the start
    notifyListeners();

    debugPrint('[ReportProvider] Attempting to submit report...');

    try {
      final submittedReport = await _reportRepository.submitReport(report);
      debugPrint('[ReportProvider] Report submitted to repository successfully.');

      // Add to user reports
      _userReports.add(submittedReport);

      // Add to nearby reports if relevant
      if (_nearbyReports.isNotEmpty) {
        _nearbyReports.add(submittedReport);
      }

      _error = null;
      return submittedReport;
    } catch (e, stackTrace) {
      _error = 'Failed to submit report: ${e.toString()}';
      debugPrint('[ReportProvider] ERROR: $_error');
      debugPrint(stackTrace.toString());
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Update an existing report
  Future<bool> updateReport(Report report) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final updatedReport = await _reportRepository.updateReport(report);
      
      // Update in user reports
      final userIndex = _userReports.indexWhere((r) => r.id == report.id);
      if (userIndex >= 0) {
        _userReports[userIndex] = updatedReport;
      }
      
      // Update in nearby reports
      final nearbyIndex = _nearbyReports.indexWhere((r) => r.id == report.id);
      if (nearbyIndex >= 0) {
        _nearbyReports[nearbyIndex] = updatedReport;
      }
      
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to update report: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Delete a report
  Future<bool> deleteReport(String id) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await _reportRepository.deleteReport(id);
      
      if (success) {
        // Remove from user reports
        _userReports.removeWhere((report) => report.id == id);
        
        // Remove from nearby reports
        _nearbyReports.removeWhere((report) => report.id == id);
      }
      
      _error = null;
      notifyListeners();
      return success;
    } catch (e) {
      _error = 'Failed to delete report: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Get a report by ID
  Future<Report?> getReportById(String id) async {
    // First check if report is in local state
    Report? report = _userReports.firstWhere((r) => r.id == id, orElse: () => 
      _nearbyReports.firstWhere((r) => r.id == id, orElse: () => null as Report));
    
    return report;
      
    // If not found locally, fetch from repository
    _isLoading = true;
    notifyListeners();
    
    try {
      report = await _reportRepository.getReportById(id);
      _error = null;
    } catch (e) {
      _error = 'Failed to get report: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
    
    return report;
  }
}
