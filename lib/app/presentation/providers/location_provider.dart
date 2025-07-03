import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
import 'dart:math' as math;

/// Provider for handling location data and map state
class LocationProvider with ChangeNotifier {
  final Completer<GoogleMapController> _controllerCompleter = Completer();
  double _latitude = 37.7749; // Default latitude (San Francisco)
  double _longitude = -122.4194; // Default longitude (San Francisco)
  double _zoom = 15.0;
  bool _isLoading = false;
  String? _error;
  List<Map<String, dynamic>> _markers = [];
  Set<Marker> _googleMapMarkers = {};
  Map<String, BitmapDescriptor> _markerIcons = {};
  
  // For marker addition
  String _selectedMarkerCategory = 'general';
  final List<String> _markerCategories = ['general', 'suspicious', 'emergency', 'resolved'];
  
  // Store recent locations
  final List<Map<String, dynamic>> _recentLocations = [];
  Timer? _locationUpdateTimer;
  
  LocationProvider() {
    _initMarkerIcons();
    
    // Start location updates timer (in a real app, this would be more sophisticated)
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      // This would be connected to actual location services
      // Simulating location updates for demonstration
      _updateLocationPeriodically();
    });
  }
  
  // Getters
  double get latitude => _latitude;
  double get longitude => _longitude;
  double get zoom => _zoom;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get markers => _markers;
  Set<Marker> get googleMapMarkers => _googleMapMarkers;
  List<String> get markerCategories => _markerCategories;
  String get selectedMarkerCategory => _selectedMarkerCategory;
  List<Map<String, dynamic>> get recentLocations => _recentLocations;
  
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
  
  /// Initialize custom marker icons for categories
  Future<void> _initMarkerIcons() async {
    // In a real implementation, we would create custom marker icons from assets
    // For now, we're using the default marker with different hues
    _markerIcons = {
      'general': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      'emergency': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      'suspicious': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      'resolved': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
    };
  }

  /// Set the marker category to use for new markers
  void setMarkerCategory(String category) {
    if (_markerCategories.contains(category)) {
      _selectedMarkerCategory = category;
      notifyListeners();
    }
  }

  /// Sets the GoogleMapController once the map is created.
  void onMapCreated(GoogleMapController controller) {
    if (!_controllerCompleter.isCompleted) {
      _controllerCompleter.complete(controller);
    }
  }

  /// Request current location from device, updating state but not moving the camera.
  Future<void> getCurrentLocation() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // This would use platform-specific location services like geolocator
      // For now, just simulate getting location with a delay
      await Future.delayed(const Duration(seconds: 1));
      
      // Simulated current location (New York)
      _latitude = 40.7128;
      _longitude = -74.0060;
      
      // Store in recent locations
      _addToRecentLocations(_latitude, _longitude, 'Current Location');
      
      _error = null;
    } catch (e) {
      _error = 'Failed to get location: ${e.toString()}';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  /// Simulate periodic location updates (in a real app, this would use actual location services)
  void _updateLocationPeriodically() {
    // Simulate small changes in location
    final random = math.Random();
    final latChange = (random.nextDouble() - 0.5) * 0.001; // Small random shift
    final lngChange = (random.nextDouble() - 0.5) * 0.001;
    
    _latitude += latChange;
    _longitude += lngChange;
    
    notifyListeners();
    _updateGoogleMapMarkers();
    
    notifyListeners();
  }
  
  /// Add a marker to the map with category
  void addMarker(String id, double latitude, double longitude, {
    String? title,
    String? snippet,
    String? type,
    Map<String, dynamic>? metadata,
  }) {
    final markerType = type ?? _selectedMarkerCategory;
    
    final markerData = {
      'id': id,
      'latitude': latitude,
      'longitude': longitude,
      'title': title,
      'snippet': snippet,
      'type': markerType,
      'createdAt': DateTime.now().toIso8601String(),
    };
    
    // Add any additional metadata if provided
    if (metadata != null) {
      markerData.addAll(metadata);
    }
    
    _markers.add(markerData);
    
    // Also add to Google Map markers
    _addGoogleMapMarker(markerData);
    
    // Store in recent locations
    _addToRecentLocations(latitude, longitude, title ?? 'Marker');
    
    notifyListeners();
  }
  
  /// Remove a marker from the map
  void removeMarker(String id) {
    _markers.removeWhere((marker) => marker['id'] == id);
    
    // Also remove from Google Map markers
    _googleMapMarkers = _googleMapMarkers.where(
      (marker) => marker.markerId != MarkerId(id)
    ).toSet();
    
    notifyListeners();
  }
  
  /// Clear all markers
  void clearMarkers() {
    _markers = [];
    _googleMapMarkers = {};
    notifyListeners();
  }
  
  /// Get markers by category
  List<Map<String, dynamic>> getMarkersByCategory(String category) {
    return _markers.where((marker) => marker['type'] == category).toList();
  }
  
  /// Update Google Maps markers from the markers list
  void _updateGoogleMapMarkers() {
    _googleMapMarkers = {};
    
    // Add current location marker
    final currentLocationMarker = Marker(
      markerId: const MarkerId('current_location'),
      position: LatLng(_latitude, _longitude),
      infoWindow: const InfoWindow(title: 'Current Location'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
    );
    
    _googleMapMarkers.add(currentLocationMarker);
    
    // Add all other markers
    for (final markerData in _markers) {
      _addGoogleMapMarker(markerData);
    }
    
    notifyListeners();
  }
  
  /// Add a Google Map marker from marker data
  void _addGoogleMapMarker(Map<String, dynamic> markerData) {
    final id = markerData['id'].toString();
    final lat = markerData['latitude'] as double;
    final lng = markerData['longitude'] as double;
    final title = markerData['title'] as String?;
    final snippet = markerData['snippet'] as String?;
    final type = markerData['type'] as String?;
    
    // Get icon based on marker type
    final BitmapDescriptor icon = _markerIcons[type] ?? 
        BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    
    final marker = Marker(
      markerId: MarkerId(id),
      position: LatLng(lat, lng),
      infoWindow: InfoWindow(
        title: title ?? 'Report',
        snippet: snippet,
      ),
      icon: icon,
    );
    
    _googleMapMarkers.add(marker);
  }
  
  /// Store a location in the recent locations list (limited to 10)
  void _addToRecentLocations(double lat, double lng, String name) {
    final location = {
      'name': name,
      'latitude': lat,
      'longitude': lng,
      'timestamp': DateTime.now().toIso8601String(),
    };
    
    _recentLocations.insert(0, location);
    
    // Limit list size
    if (_recentLocations.length > 10) {
      _recentLocations.removeLast();
    }
  }
  
  /// Update markers based on reports
  void updateMarkersFromReports(List<dynamic> reports) {
    clearMarkers();
    
    for (final report in reports) {
      // This is a simplified implementation
      // In a real app, you would parse location from the report
      // and use appropriate icons based on report type
      String type = 'general';
      if (report.isEmergency) {
        type = 'emergency';
      } else if (report.isSuspicious) {
        type = 'suspicious';
      } else if (report.isResolved) {
        type = 'resolved';
      }
      
      addMarker(
        report.id,
        report.latitude ?? (_latitude + (0.01 * (reports.indexOf(report) % 5 - 2))),
        report.longitude ?? (_longitude + (0.01 * (reports.indexOf(report) % 3 - 1))),
        title: report.title,
        snippet: report.description,
        type: type,
      );
    }
    
    // Animate the camera to the first report's location to frame the results
    if (reports.isNotEmpty) {
      final firstReport = reports.first;
      final lat = firstReport.latitude ?? _latitude;
      final lng = firstReport.longitude ?? _longitude;
      
      _controllerCompleter.future.then((controller) {
        controller.animateCamera(CameraUpdate.newCameraPosition(
          CameraPosition(target: LatLng(lat, lng), zoom: 12.0),
        ));
      });
    }

    // Update Google Map markers
    _updateGoogleMapMarkers();
  }
  
  /// Moves the camera to the user's current location.
  Future<void> centerOnCurrentLocation() async {
    await getCurrentLocation(); // First, update the location data

    try {
      final controller = await _controllerCompleter.future;
      controller.animateCamera(CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(_latitude, _longitude),
          zoom: 15.0,
        ),
      ));
    } catch (e) {
      _error = 'Could not move camera: ${e.toString()}';
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    // Dispose the controller when the provider is disposed
    _controllerCompleter.future.then((controller) => controller.dispose());
    super.dispose();
  }
}
