import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/domain/models/user_notification.dart';

/// Service responsible for local data storage and caching
abstract class LocalStorageService {
  /// Report caching methods
  Future<void> cacheReport(Report report);
  Future<void> cacheReports(List<Report> reports);
  Future<Report?> getCachedReportById(String id);
  Future<List<Report>> getCachedReports();
  Future<List<Report>> getCachedReportsNearby(double latitude, double longitude, double radiusInKm);
  Future<void> removeCachedReport(String id);
  Future<void> clearCachedReports();
  
  /// Offline sync queue methods
  Future<void> queueReportForSync(Report report);
  Future<void> queueReportUpdateForSync(Report report);
  Future<void> queueReportDeletionForSync(String id);
  Future<List<Map<String, dynamic>>> getPendingSyncOperations();
  Future<void> markSyncOperationComplete(String operationId);
  
  /// User data methods
  Future<void> saveUserData(Map<String, dynamic> userData);
  Future<Map<String, dynamic>?> getUserData();
  Future<void> clearUserData();
  
  /// Auth token methods
  Future<void> saveAuthToken(String token);
  Future<String?> getAuthToken();
  Future<void> clearAuthToken();
  
  /// Notification methods
  Future<void> saveNotification(UserNotification notification);
  Future<List<UserNotification>> getNotifications();
  Future<void> removeNotification(String id);
  Future<void> clearNotifications();

  /// App settings methods
  Future<void> saveAppSettings(Map<String, dynamic> settings);
  Future<Map<String, dynamic>> getAppSettings();
}
