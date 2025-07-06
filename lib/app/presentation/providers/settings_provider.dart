import 'package:flutter/material.dart';
import 'package:lori/app/data/services/api_service.dart';
import 'package:lori/app/data/services/local_storage_service.dart';

/// Provider for handling app settings and notifications
class SettingsProvider with ChangeNotifier {
  final ApiService _apiService;
  final LocalStorageService _localStorageService;
  
  Map<String, bool> _notificationSettings = {
    'safetyAlerts': true,
    'securityUpdates': true,
    'reportUpdates': true,
    'communityAlerts': true,
  };
  
  bool _notificationsEnabled = true;
  bool _locationSharingEnabled = true;
  
  List<String> _monitoredAreas = [];
  List<String> _notifications = [];
  bool _isLoading = false;
  String? _error;
  
  SettingsProvider(this._apiService, this._localStorageService);
  
  Map<String, bool> get notificationSettings => _notificationSettings;
  List<String> get monitoredAreas => _monitoredAreas;
  List<String> get notifications => _notifications;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get notificationsEnabled => _notificationsEnabled;
  bool get locationSharingEnabled => _locationSharingEnabled;
  
  /// Initialize settings from local storage
  Future<void> initialize() async {
    debugPrint('SettingsProvider: Initializing...');
    _isLoading = true;
    notifyListeners();

    try {
      // Get app settings from local storage
      debugPrint('SettingsProvider: Getting app settings from local storage...');
      final settings = await _localStorageService.getAppSettings();
      debugPrint('SettingsProvider: App settings loaded.');

      // Parse notification settings
      if (settings.containsKey('notificationSettings')) {
        _notificationSettings = Map<String, bool>.from(settings['notificationSettings']);
        debugPrint('SettingsProvider: Notification settings parsed.');
      }

      // Parse monitored areas
      if (settings.containsKey('monitoredAreas')) {
        _monitoredAreas = List<String>.from(settings['monitoredAreas']);
        debugPrint('SettingsProvider: Monitored areas parsed.');
      }

      _error = null;
    } catch (e) {
      _error = 'Failed to load settings: ${e.toString()}';
      debugPrint('SettingsProvider: Error during initialization: $_error');
    } finally {
      _isLoading = false;
      notifyListeners();
      debugPrint('SettingsProvider: Initialization finished.');
    }
  }
  
  /// Update notification settings
  Future<bool> updateNotificationSettings(Map<String, bool> settings) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      final success = await _apiService.updateNotificationSettings(settings);
      
      if (success) {
        _notificationSettings = settings;
        
        // Save to local storage
        final appSettings = await _localStorageService.getAppSettings();
        appSettings['notificationSettings'] = _notificationSettings;
        await _localStorageService.saveAppSettings(appSettings);
      }
      
      _error = null;
      notifyListeners();
      return success;
    } catch (e) {
      _error = 'Failed to update notification settings: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Toggle a specific notification setting
  Future<bool> toggleNotificationSetting(String key, bool value) async {
    final updatedSettings = Map<String, bool>.from(_notificationSettings);
    updatedSettings[key] = value;
    return await updateNotificationSettings(updatedSettings);
  }
  
  /// Add a monitored area
  Future<bool> addMonitoredArea(String area) async {
    if (_monitoredAreas.contains(area)) {
      return true; // Already exists
    }
    
    _isLoading = true;
    notifyListeners();
    
    try {
      _monitoredAreas.add(area);
      
      // Save to local storage
      final appSettings = await _localStorageService.getAppSettings();
      appSettings['monitoredAreas'] = _monitoredAreas;
      await _localStorageService.saveAppSettings(appSettings);
      
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to add monitored area: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Remove a monitored area
  Future<bool> removeMonitoredArea(String area) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _monitoredAreas.remove(area);
      
      // Save to local storage
      final appSettings = await _localStorageService.getAppSettings();
      appSettings['monitoredAreas'] = _monitoredAreas;
      await _localStorageService.saveAppSettings(appSettings);
      
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Failed to remove monitored area: ${e.toString()}';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Load notifications
  Future<void> loadNotifications() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _notifications = await _apiService.getNotifications();
      _error = null;
    } catch (e) {
      _error = 'Failed to load notifications: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Clear all notifications
  void clearNotifications() {
    _notifications = [];
    notifyListeners();
  }
  
  /// Load user settings from storage and API
  Future<void> loadSettings() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // Get settings from local storage first
      final settings = await _localStorageService.getAppSettings();
      
      // Update notification settings
      if (settings.containsKey('notificationsEnabled')) {
        _notificationsEnabled = settings['notificationsEnabled'] as bool;
      }
      
      // Update location sharing settings
      if (settings.containsKey('locationSharingEnabled')) {
        _locationSharingEnabled = settings['locationSharingEnabled'] as bool;
      }
      
      // Try to sync with server if possible
      try {
        final serverSettings = await _apiService.getUserSettings();
        if (serverSettings != null) {
          if (serverSettings.containsKey('notificationsEnabled')) {
            _notificationsEnabled = serverSettings['notificationsEnabled'] as bool;
          }
          if (serverSettings.containsKey('locationSharingEnabled')) {
            _locationSharingEnabled = serverSettings['locationSharingEnabled'] as bool;
          }
        }
      } catch (e) {
        // Silently fail if server sync fails, we'll use local data
      }
      
      _error = null;
    } catch (e) {
      _error = 'Failed to load settings: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Toggle notifications on/off
  Future<void> toggleNotifications() async {
    _notificationsEnabled = !_notificationsEnabled;
    notifyListeners();
    
    try {
      // Save to local storage first for immediate effect
      final appSettings = await _localStorageService.getAppSettings();
      appSettings['notificationsEnabled'] = _notificationsEnabled;
      await _localStorageService.saveAppSettings(appSettings);
      
      // Then try to sync with server
      await _apiService.updateUserSettings({'notificationsEnabled': _notificationsEnabled});
    } catch (e) {
      _error = 'Failed to update notification settings: ${e.toString()}';
      notifyListeners();
    }
  }
  
  /// Toggle location sharing on/off
  Future<void> toggleLocationSharing() async {
    _locationSharingEnabled = !_locationSharingEnabled;
    notifyListeners();
    
    try {
      // Save to local storage first for immediate effect
      final appSettings = await _localStorageService.getAppSettings();
      appSettings['locationSharingEnabled'] = _locationSharingEnabled;
      await _localStorageService.saveAppSettings(appSettings);
      
      // Then try to sync with server
      await _apiService.updateUserSettings({'locationSharingEnabled': _locationSharingEnabled});
    } catch (e) {
      _error = 'Failed to update location sharing settings: ${e.toString()}';
      notifyListeners();
    }
  }
}
