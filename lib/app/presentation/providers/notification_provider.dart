import 'package:flutter/material.dart';
import 'package:lori/app/data/services/local_storage_service.dart';
import 'package:lori/app/domain/models/user_notification.dart';

/// Provider that manages the list of user notifications that have been
/// persisted locally and offers helpers for loading, deleting and clearing.
class NotificationProvider with ChangeNotifier {
  final LocalStorageService _localStorageService;

  NotificationProvider(this._localStorageService);

  List<UserNotification> _notifications = [];
  bool _isLoading = false;
  String? _error;

  List<UserNotification> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Load notifications from local storage, optionally filtering for the last
  /// [hours] hours.
  Future<void> loadNotifications({int hours = 24}) async {
    _isLoading = true;
    notifyListeners();
    try {
      final all = await _localStorageService.getNotifications();
      final cutoff = DateTime.now().subtract(Duration(hours: hours));
      _notifications = all.where((n) => n.timestamp.isAfter(cutoff)).toList();
      _error = null;
    } catch (e) {
      _error = 'Failed to load notifications: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addNotification(UserNotification notification) async {
    await _localStorageService.saveNotification(notification);
    _notifications.insert(0, notification);
    notifyListeners();
  }

  Future<void> deleteNotification(String id) async {
    await _localStorageService.removeNotification(id);
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }

  Future<void> clearNotifications() async {
    await _localStorageService.clearNotifications();
    _notifications.clear();
    notifyListeners();
  }
}
