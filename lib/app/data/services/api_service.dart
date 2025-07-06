import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/domain/models/user.dart';

/// Service responsible for making API calls to the backend
abstract class ApiService {
  /// Authentication methods
  Future<User> signInAnonymously();
  Future<User> signInWithGoogle();
  Future<User> signInWithFacebook();
  Future<User> linkAccountWithEmail(String email, String password);
  Future<bool> signOut();
  
  /// User methods
  Future<User> getCurrentUser();
  Future<User> updateUserProfile(User user);
  Future<bool> verifyUserIdentity(Map<String, dynamic> verificationData);
  
  /// Report methods
  Future<List<Report>> getUserReports();
  Future<Report?> getReportById(String id);
  Future<Report> submitReport(Report report);
  Future<Report> updateReport(Report report);
  Future<bool> deleteReport(String id);
  Future<List<Report>> getNearbyReports(double latitude, double longitude, double radiusInKm);
  Future<List<Report>> getAllReports();
  
  /// Notification methods
  Future<bool> updateNotificationSettings(Map<String, bool> settings);
  Future<List<String>> getNotifications();
  
  /// Settings methods
  Future<Map<String, dynamic>?> getUserSettings();
  Future<bool> updateUserSettings(Map<String, dynamic> settings);
}
