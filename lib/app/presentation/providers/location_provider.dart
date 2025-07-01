import 'package:flutter/material.dart';

/// Provider for handling location data and map state
class LocationProvider with ChangeNotifier {
  double _latitude = 37.7749; // Default latitude (San Francisco)
  double _longitude = -122.4194; // Default longitude (San Francisco)
  double _zoom = 15.0;
  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _markers = [];
  
  LocationProvider();
  
  // Getters
  double get latitude => _latitude;
  double get longitude => _longitude;
  double get zoom => _zoom;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get markers => _markers;
  
  /// Update current location
  void updateLocation(double latitude, double longitude) {
    _latitude = latitude;
    _longitude = longitude;
    notifyListeners();
  }
  
  /// Update map zoom level
  void updateZoom(double zoom) {
    _zoom = zoom;
    notifyListeners();
  }
  
  /// Request current location from device
  Future<void> getCurrentLocation() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // This would use platform-specific location services
      // For now, just simulate getting location with a delay
      await Future.delayed(const Duration(seconds: 1));
      
      // Simulated current location (New York)
      _latitude = 40.7128;
      _longitude = -74.0060;
      _error = null;
    } catch (e) {
      _error = 'Failed to get location: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Add a marker to the map
  void addMarker(String id, double latitude, double longitude, {String? title, String? snippet, IconData? icon}) {
    _markers.add({
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'title': title,
      'snippet': snippet,
      'icon': icon,
    });
    notifyListeners();
  }
  
  /// Remove a marker from the map
  void removeMarker(String id) {
    _markers.removeWhere((marker) => marker['id'] == id);
    notifyListeners();
  }
  
  /// Clear all markers
  void clearMarkers() {
    _markers = [];
    notifyListeners();
  }
  
  /// Update markers based on reports
  void updateMarkersFromReports(List<dynamic> reports) {
    clearMarkers();
    
    for (final report in reports) {
      // This is a simplified implementation
      // In a real app, you would parse location from the report
      // and use appropriate icons based on report type
      addMarker(
        report.id,
        _latitude + (0.01 * (reports.indexOf(report) % 5 - 2)),
        _longitude + (0.01 * (reports.indexOf(report) % 3 - 1)),
        title: report.title,
        snippet: report.description,
      );
    }
  }
}
