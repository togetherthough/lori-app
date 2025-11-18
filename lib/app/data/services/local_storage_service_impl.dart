import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/data/services/local_storage_service.dart';
import 'package:lori/app/domain/models/user_notification.dart';

/// Implementation of LocalStorageService using SharedPreferences
/// This is a placeholder implementation that would be integrated with Room in Kotlin
class LocalStorageServiceImpl implements LocalStorageService {
  // Keys for SharedPreferences
  static const String _reportsKey = 'cached_reports';
  static const String _pendingSyncKey = 'pending_sync';
  static const String _userDataKey = 'user_data';
  static const String _authTokenKey = 'auth_token';
  static const String _appSettingsKey = 'app_settings';
  static const String _notificationsKey = 'user_notifications';

  // Get SharedPreferences instance
  Future<SharedPreferences> _getPrefs() async {
    return await SharedPreferences.getInstance();
  }

  @override
  Future<void> cacheReport(Report report) async {
    final prefs = await _getPrefs();
    final reports = await getCachedReports();
    
    // Replace existing report or add new one
    final index = reports.indexWhere((r) => r.id == report.id);
    if (index >= 0) {
      reports[index] = report;
    } else {
      reports.add(report);
    }
    
    // Save updated reports list
    await prefs.setString(_reportsKey, jsonEncode(reports.map((r) => r.toJson()).toList()));
  }

  @override
  Future<void> cacheReports(List<Report> reports) async {
    final prefs = await _getPrefs();
    final existingReports = await getCachedReports();
    
    // Merge new reports with existing ones
    for (final report in reports) {
      final index = existingReports.indexWhere((r) => r.id == report.id);
      if (index >= 0) {
        existingReports[index] = report;
      } else {
        existingReports.add(report);
      }
    }
    
    // Save updated reports list
    await prefs.setString(_reportsKey, jsonEncode(existingReports.map((r) => r.toJson()).toList()));
  }

  @override
  Future<Report?> getCachedReportById(String id) async {
    final reports = await getCachedReports();
    try {
      return reports.firstWhere((report) => report.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<Report>> getCachedReports() async {
    final prefs = await _getPrefs();
    final reportsJson = prefs.getString(_reportsKey);
    
    if (reportsJson == null) {
      return [];
    }
    
    try {
      final List<dynamic> reportsList = jsonDecode(reportsJson);
      return reportsList.map((json) => Report.fromJson(json)).toList();
    } catch (e) {
      // If there's an error parsing, return empty list
      return [];
    }
  }

  @override
  Future<List<Report>> getCachedReportsNearby(double latitude, double longitude, double radiusInKm) async {
    // In a real implementation, this would use Room with geospatial queries
    // For now, just return all cached reports as a placeholder
    return await getCachedReports();
  }

  @override
  Future<void> removeCachedReport(String id) async {
    final prefs = await _getPrefs();
    final reports = await getCachedReports();
    
    // Remove report with matching ID
    reports.removeWhere((report) => report.id == id);
    
    // Save updated reports list
    await prefs.setString(_reportsKey, jsonEncode(reports.map((r) => r.toJson()).toList()));
  }

  @override
  Future<void> clearCachedReports() async {
    final prefs = await _getPrefs();
    await prefs.remove(_reportsKey);
  }

  @override
  Future<void> queueReportForSync(Report report) async {
    final prefs = await _getPrefs();
    final pendingOperations = await getPendingSyncOperations();
    
    // Add new sync operation
    pendingOperations.add({
      'id': 'sync_${DateTime.now().millisecondsSinceEpoch}',
      'type': 'create',
      'data': report.toJson(),
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    // Save updated sync operations
    await prefs.setString(_pendingSyncKey, jsonEncode(pendingOperations));
  }

  @override
  Future<void> queueReportUpdateForSync(Report report) async {
    final prefs = await _getPrefs();
    final pendingOperations = await getPendingSyncOperations();
    
    // Add update sync operation
    pendingOperations.add({
      'id': 'sync_${DateTime.now().millisecondsSinceEpoch}',
      'type': 'update',
      'data': report.toJson(),
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    // Save updated sync operations
    await prefs.setString(_pendingSyncKey, jsonEncode(pendingOperations));
  }

  @override
  Future<void> queueReportDeletionForSync(String id) async {
    final prefs = await _getPrefs();
    final pendingOperations = await getPendingSyncOperations();
    
    // Add delete sync operation
    pendingOperations.add({
      'id': 'sync_${DateTime.now().millisecondsSinceEpoch}',
      'type': 'delete',
      'data': {'id': id},
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    // Save updated sync operations
    await prefs.setString(_pendingSyncKey, jsonEncode(pendingOperations));
  }

  @override
  Future<List<Map<String, dynamic>>> getPendingSyncOperations() async {
    final prefs = await _getPrefs();
    final operationsJson = prefs.getString(_pendingSyncKey);
    
    if (operationsJson == null) {
      return [];
    }
    
    try {
      final List<dynamic> operationsList = jsonDecode(operationsJson);
      return operationsList.cast<Map<String, dynamic>>();
    } catch (e) {
      // If there's an error parsing, return empty list
      return [];
    }
  }

  @override
  Future<void> markSyncOperationComplete(String operationId) async {
    final prefs = await _getPrefs();
    final pendingOperations = await getPendingSyncOperations();
    
    // Remove operation with matching ID
    pendingOperations.removeWhere((op) => op['id'] == operationId);
    
    // Save updated sync operations
    await prefs.setString(_pendingSyncKey, jsonEncode(pendingOperations));
  }

  @override
  Future<void> saveUserData(Map<String, dynamic> userData) async {
    final prefs = await _getPrefs();
    await prefs.setString(_userDataKey, jsonEncode(userData));
  }

  @override
  Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await _getPrefs();
    final userDataJson = prefs.getString(_userDataKey);
    
    if (userDataJson == null) {
      return null;
    }
    
    try {
      return jsonDecode(userDataJson) as Map<String, dynamic>;
    } catch (e) {
      return null;
    }
  }

  @override
  Future<void> clearUserData() async {
    final prefs = await _getPrefs();
    await prefs.remove(_userDataKey);
  }

  @override
  Future<void> saveAuthToken(String token) async {
    final prefs = await _getPrefs();
    await prefs.setString(_authTokenKey, token);
  }

  @override
  Future<String?> getAuthToken() async {
    final prefs = await _getPrefs();
    return prefs.getString(_authTokenKey);
  }

  @override
  Future<void> clearAuthToken() async {
    final prefs = await _getPrefs();
    await prefs.remove(_authTokenKey);
  }

  @override
  Future<void> saveAppSettings(Map<String, dynamic> settings) async {
    final prefs = await _getPrefs();
    await prefs.setString(_appSettingsKey, jsonEncode(settings));
  }

  @override
  Future<Map<String, dynamic>> getAppSettings() async {
    final prefs = await _getPrefs();
    final jsonStr = prefs.getString(_appSettingsKey);
    if (jsonStr == null) return {};
    try {
      return jsonDecode(jsonStr) as Map<String, dynamic>;
    } catch (e) {
      return {};
    }
  }

  // ================= Notification storage =================
  @override
  Future<void> saveNotification(UserNotification notification) async {
    final prefs = await _getPrefs();
    final existing = await getNotifications();
    // replace or add
    final idx = existing.indexWhere((n) => n.id == notification.id);
    if (idx >= 0) {
      existing[idx] = notification;
    } else {
      existing.insert(0, notification); // newest first
    }
    await prefs.setString(
      _notificationsKey,
      jsonEncode(existing.map((n) => n.toJson()).toList()),
    );
  }

  @override
  Future<List<UserNotification>> getNotifications() async {
    final prefs = await _getPrefs();
    final jsonStr = prefs.getString(_notificationsKey);
    if (jsonStr == null) return [];
    try {
      final List<dynamic> list = jsonDecode(jsonStr);
      return list.map((e) => UserNotification.fromJson(e)).toList();
    } catch (e) {
      return [];
    }
  }

  @override
  Future<void> removeNotification(String id) async {
    final prefs = await _getPrefs();
    final existing = await getNotifications();
    existing.removeWhere((n) => n.id == id);
    await prefs.setString(
      _notificationsKey,
      jsonEncode(existing.map((n) => n.toJson()).toList()),
    );
  }

  @override
  Future<void> clearNotifications() async {
    final prefs = await _getPrefs();
    await prefs.remove(_notificationsKey);
  }
}
