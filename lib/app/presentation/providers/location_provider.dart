import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'dart:async';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'dart:math' as math;
import 'package:flutter_google_places_sdk/flutter_google_places_sdk.dart' as places;
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geocoding/geocoding.dart';

/// Provider for handling location data and map state
class LocationProvider with ChangeNotifier {
  GoogleMapController? _mapController;
  final Completer<GoogleMapController> _controllerCompleter = Completer();
  double _latitude = 37.7749; // Default latitude (San Francisco)
  double _longitude = -122.4194; // Default longitude (San Francisco)
  double _zoom = 15.0;
  
  // Google Maps / Places search state
  String _searchQuery = '';
  List<places.AutocompletePrediction> _predictions = [];
  List<Map<String, dynamic>> _searchResults = [];
  
  // Session token for Places API
  String? _sessionToken;
  
  // Places SDK instance
  places.FlutterGooglePlacesSdk? _places;

  /// Places Web Service API key retrieved from .env (see README).
  // Get the actual API key from .env
  static String get _placesApiKey => dotenv.env['PLACES_API_KEY'] ?? '';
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
  bool _isInitialized = false;

  LocationProvider() {
    // The constructor is now intentionally lightweight.
    // All heavy initialization is deferred to the init() method.
  }

  /// Initializes the provider by fetching the current location and loading reports.
  /// This should be called after the provider is created, e.g., in initState of a widget.
  ///
  /// Example usage in a StatefulWidget:
  /// @override
  /// void initState() {
  ///   super.initState();
  ///   // Use listen: false to avoid rebuilding the widget tree during initialization.
  ///   Provider.of<LocationProvider>(context, listen: false).init();
  /// }
  Future<void> init() async {
    if (_isInitialized) {
      return;
    }

    _initMarkerIcons();

    // Initialize Places SDK if API key is available
    try {
      final apiKey = _placesApiKey;
      debugPrint('Initializing Places SDK with API key: ${apiKey.isNotEmpty ? "${apiKey.substring(0, apiKey.length > 4 ? 4 : apiKey.length)}..." : "<empty>"}');

      if (apiKey.isNotEmpty) {
        _places = places.FlutterGooglePlacesSdk(apiKey);
        debugPrint('Places SDK initialized successfully');
      } else {
        debugPrint('Places API key missing - search functionality will be limited');
        _error = 'Google Places API key not configured. Some features will be limited.';
      }
    } catch (e) {
      debugPrint('Error initializing Places SDK: ${e.toString()}');
      _error = 'Error initializing map services. Please try again later.';
    }

    // Generate initial session token
    _generateSessionToken();

    // Start location updates timer (in a real app, this would be more sophisticated)
    _locationUpdateTimer = Timer.periodic(const Duration(minutes: 3), (_) {
      _simulateLocationUpdate();
    });
    
    await getCurrentLocation();
    // The following methods are now handled in home_screen.dart to ensure proper data handling.
    // await loadSuspiciousReports();
    _isInitialized = true;
  }
  
  // Getters for state
  double get latitude => _latitude;
  double get longitude => _longitude;
  double get zoom => _zoom;
  String get searchQuery => _searchQuery;
  List<places.AutocompletePrediction> get predictions => _predictions;
  List<Map<String, dynamic>> get searchResults => _searchResults;
  bool get isLoading => _isLoading;
  String? get error => _error;
  List<Map<String, dynamic>> get markers => _markers;
  Set<Marker> get googleMapMarkers => _googleMapMarkers;
  List<String> get markerCategories => _markerCategories;
  String get selectedMarkerCategory => _selectedMarkerCategory;
  List<Map<String, dynamic>> get recentLocations => _recentLocations;

  /// Initialize custom marker icons for categories
  void _initMarkerIcons() {
    // In a real implementation, we would create custom marker icons from assets
    // For now, we're using the default marker with different hues
    _markerIcons = {
      'general': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
      'suspicious': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange),
      'emergency': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      'resolved': BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
    };
  }

  /// Register the map controller when the map is created
  void onMapCreated(GoogleMapController controller) {
    if (!_controllerCompleter.isCompleted) {
      _controllerCompleter.complete(controller);
    }
    _mapController = controller;

    // Move camera to the initial location once the map is ready
    controller.animateCamera(CameraUpdate.newCameraPosition(
      CameraPosition(
        target: LatLng(_latitude, _longitude),
        zoom: _zoom,
      ),
    ));
  }

  /// Update selected marker category
  void setMarkerCategory(String category) {
    if (_markerCategories.contains(category)) {
      _selectedMarkerCategory = category;
      notifyListeners();
    }
  }

  /// Set map zoom level
  void setZoom(double zoom) {
    _zoom = zoom;
    notifyListeners();
  }

  /// Request location permission from the user
  Future<bool> _requestLocationPermission() async {
    var status = await Permission.location.status;
    if (status.isDenied) {
      // Request permission
      status = await Permission.location.request();
    }

    if (status.isPermanentlyDenied) {
      // Open app settings so user can grant permission
      await openAppSettings();
      return false;
    }
    
    return status.isGranted;
  }

  /// Get current location (real)
  Future<void> getCurrentLocation() async {
    _isLoading = true;
    notifyListeners();

    try {
      final permissionGranted = await _requestLocationPermission();
      if (!permissionGranted) {
        _error = 'Location permission denied.';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      _latitude = position.latitude;
      _longitude = position.longitude;
      _error = null;
    } catch (e) {
      _error = 'Failed to get current location: ${e.toString()}';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Add a marker to the map with given details
  void addMarker(String id, double lat, double lng, {
    String? title,
    String? snippet,
    String? type,
    Map<String, dynamic>? metadata,
  }) {
    final markerType = type ?? _selectedMarkerCategory;
    final BitmapDescriptor icon = _markerIcons[markerType] ??
        BitmapDescriptor.defaultMarker;

    // Add or update the marker in the Google Maps specific set
    _googleMapMarkers.removeWhere((m) => m.markerId.value == id);
    _googleMapMarkers.add(
      Marker(
        markerId: MarkerId(id),
        position: LatLng(lat, lng),
        infoWindow: InfoWindow(
          title: title ?? 'Report',
          snippet: snippet,
        ),
        icon: icon,
      ),
    );

    // Also add or update the marker in the generic list for PlatformMap
    _markers.removeWhere((m) => m['id'] == id);
    _markers.add({
      'id': id,
      'lat': lat,
      'lng': lng,
      'title': title ?? 'Report',
      'snippet': snippet ?? '',
      'type': markerType,
      if (metadata != null) 'metadata': metadata,
    });

    notifyListeners();
  }

  /// Generate a new session token for Places API requests
  void _generateSessionToken() {
    _sessionToken = const Uuid().v4();
  }

  
  /// Convert Places SDK LatLng to Google Maps LatLng
  LatLng _convertToMapsLatLng(places.LatLng placesLatLng) {
    return LatLng(placesLatLng.lat, placesLatLng.lng);
  }

  /// Convert Google Maps LatLng to Places SDK LatLng
  places.LatLng _convertToPlacesLatLng(LatLng mapsLatLng) {
    return places.LatLng(lat: mapsLatLng.latitude, lng: mapsLatLng.longitude);
  }
  
  /// Generate mock location for a search query when Places SDK is not available
  /// This is only for demo purposes when API key is not available
  Future<void> _moveToMockLocation(String query) async {
    // Generate a pseudo-random but consistent location based on the query text
    // This is just for demonstration when we don't have a real Places API key
    final hash = query.codeUnits.fold<int>(0, (prev, element) => prev + element);
    final random = math.Random(hash);
    
    // Generate a location that's somewhat nearby the current location
    final lat = _latitude + (random.nextDouble() - 0.5) * 0.05;
    final lng = _longitude + (random.nextDouble() - 0.5) * 0.05;
    
    // Add a marker for the mock location
    addMarker(
      'mock_search_${DateTime.now().millisecondsSinceEpoch}',
      lat,
      lng,
      title: '$query (Mock Location)',
      snippet: 'Mock location - places API key not configured',
      type: 'general',
    );
    
    // Move the camera to the mock location
    try {
      if (_mapController == null) return;
      final controller = _mapController!;
      controller.animateCamera(CameraUpdate.newCameraPosition(
        CameraPosition(target: LatLng(lat, lng), zoom: 15.0),
      ));
    } catch (e) {
      debugPrint('Error moving camera to mock location: ${e.toString()}');
    }
  }
  
  /// Add a location to recent locations list
  void _addToRecentLocations(double lat, double lng, String title) {
    // Add to beginning of list, limit to 5 items
    _recentLocations.insert(0, {
      'title': title,
      'latitude': lat,
      'longitude': lng,
      'timestamp': DateTime.now().toIso8601String(),
    });
    
    // Keep only the most recent 5
    if (_recentLocations.length > 5) {
      _recentLocations.removeLast();
    }
  }
  
  /// Simulate location update (for demo purposes)
  void _simulateLocationUpdate() {
    // Slightly move the location (random drift)
    final random = math.Random();
    _latitude += (random.nextDouble() - 0.5) * 0.005;
    _longitude += (random.nextDouble() - 0.5) * 0.005;
    notifyListeners();
  }


  /// Search places using Google Places SDK
  Future<bool> searchPlace(String query) async {
    if (query.trim().isEmpty) return false;

    _isLoading = true;
    _searchQuery = query;
    _predictions = [];
    _searchResults = [];

    // Generate a session token if we don't have one
    if (_sessionToken == null) {
      _generateSessionToken();
    }

    // Check if Places SDK is available
    if (_places == null) {
      // Provide mock results for testing when Places SDK isn't available
      debugPrint('Using mock search results since Places SDK is not initialized');
      await Future.delayed(const Duration(milliseconds: 800)); // Simulate network delay
      
      // Create a mock prediction result
      final mockPlaceId = 'mock_${DateTime.now().millisecondsSinceEpoch}';
      _searchResults = [
        {
          'description': '$query (Mock Result)',
          'place_id': mockPlaceId,
        },
        {
          'description': '$query City Center (Mock)',
          'place_id': '${mockPlaceId}_2',
        },
      ];
      
      // Create a simpler fallback when SDK isn't available: use empty predictions list
      // and just rely on the searchResults map data for UI display
      _predictions = [];
      
      // Move map to approximate location based on query name
      // This is a fallback when we can't use the Places SDK to get real coordinates
      _moveToMockLocation(query);
      
      _isLoading = false;
      _error = 'Using mock data - Place details may be limited.';
      notifyListeners();
      return true;
    }

    try {
      // Get the current map view to create a location bias
      places.LatLngBounds? bias;
      if (_mapController != null) {
        try {
          final LatLngBounds visibleRegion = await _mapController!.getVisibleRegion();
          bias = places.LatLngBounds(
            southwest: _convertToPlacesLatLng(visibleRegion.southwest),
            northeast: _convertToPlacesLatLng(visibleRegion.northeast),
          );
          debugPrint('Applying location bias to search');
        } catch (e) {
          debugPrint('Could not get visible region for location bias: $e');
          // Fail silently and proceed without bias
        }
      }

      // Use API call with location bias and no country restrictions
      final result = await _places!.findAutocompletePredictions(
        query,
        locationBias: bias,
      );
      
      _predictions = result.predictions;
      
      // Convert to format expected by existing code
      _searchResults = _predictions.map((prediction) => {
        'description': prediction.fullText,
        'place_id': prediction.placeId,
      }).toList();

      // If exactly one result, move immediately
      if (_predictions.length == 1) {
        await selectSearchResult(_predictions.first, addToRecent: false);
      }

      _isLoading = false;
      _error = null;
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Search failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Retrieve place details and move camera
  Future<void> selectSearchResult(places.AutocompletePrediction prediction, {bool addToRecent = true}) async {
    final placeId = prediction.placeId;
    debugPrint('Selecting place with ID: $placeId');
    
    // Safety check
    if (_places == null) {
      debugPrint('Places SDK not initialized, cannot fetch details');
      return;
    }

    try {
      debugPrint('Fetching place details using Places SDK');
      _isLoading = true;
      // notifyListeners(); // Removed to prevent camera animation cancellation. The UI will update after the place details are fetched.
      
      // Fetch place details using Places SDK with correct parameters
      final placeResult = await _places!.fetchPlace(
        placeId,
        fields: [
          places.PlaceField.Location,
          places.PlaceField.Name,
          places.PlaceField.Address,
          places.PlaceField.Types,
        ],
        // Note: sessionToken is used only for autocomplete, not for fetchPlace
      );

      // Generate new token as recommended by Google (after each details fetch)
      _generateSessionToken();
      debugPrint('Fetched place details successfully');

      // Extract place details
      final place = placeResult.place;
      if (place == null || place.latLng == null) {
        _error = 'Place details incomplete';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final latLng = place.latLng!;
      final lat = latLng.lat;
      final lng = latLng.lng;
      final String name = placeResult.place!.name ?? prediction.fullText;
      final String fullAddress = place.address ?? 'No address available';

      // Update provider's location state
      _latitude = lat;
      _longitude = lng;
      
      debugPrint('Selected place: $name at $lat, $lng');

      // Add to recent locations for easy access later
      if (addToRecent) {
        _addToRecentLocations(lat, lng, name);
      }

      // Add a marker for this place
      addMarker(
        'search_result_${DateTime.now().millisecondsSinceEpoch}',
        lat,
        lng,
        title: name,
        snippet: fullAddress,
        type: 'general',
      );

      // Move camera - convert Places SDK LatLng to Google Maps LatLng
      try {
        debugPrint('Moving camera to selected location');
        final controller = await _controllerCompleter.future;
        await controller.animateCamera(CameraUpdate.newLatLngZoom(
          LatLng(lat, lng), 15.0
        ));
        debugPrint('Camera moved successfully');
      } catch (mapError) {
        debugPrint('Error moving camera: $mapError');
        _error = 'Error updating map view';
      }
      
      _isLoading = false;
      _error = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to get place details: ${e.toString()}');
      _error = 'Failed to get place details: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Support for older code - select search result by map
  Future<void> selectSearchResult2(Map<String, dynamic> result, {bool addToRecent = true}) async {
    final placeId = result['place_id'];
    final description = result['description'] ?? 'Unknown Place';
    
    // Check if this is a mock result (starts with 'mock_')
    if (placeId.toString().startsWith('mock_')) {
      // For mock results, just move to a deterministic mock location
      await _moveToMockLocation(description.split(' (')[0]); // Use the main part of the description
      return;
    }
    
    // For real results with Places SDK available, try to find the prediction
    if (_places != null && _predictions.isNotEmpty) {
      // Find matching prediction
      places.AutocompletePrediction? foundPrediction;
      
      for (var pred in _predictions) {
        if (pred.placeId == placeId) {
          foundPrediction = pred;
          break;
        }
      }
      
      // If prediction found, use it
      if (foundPrediction != null) {
        return selectSearchResult(foundPrediction, addToRecent: addToRecent);
      }
    }
    
    // Fallback - if we get here, we couldn't find the prediction or Places SDK is unavailable
    _error = 'Unable to get place details for selected location';
    notifyListeners();
    
    // Try to show something based on the description
    await _moveToMockLocation(description);
  }

  /// Fetches place details for a given placeId and returns location and address.
  Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    if (_places == null) {
      _error = 'Places API not initialized.';
      notifyListeners();
      return null;
    }

    try {
      final response = await _places!.fetchPlace(placeId, fields: [places.PlaceField.Address, places.PlaceField.Location]);
      
      if (response.place != null) {
        final place = response.place!;
        final location = place.latLng != null ? _convertToMapsLatLng(place.latLng!) : null;
        final address = place.address;

        if (location != null && address != null) {
          return {
            'location': location,
            'address': address,
          };
        }
      }
    } catch (e) {
      _error = 'Failed to fetch place details: ${e.toString()}';
      notifyListeners();
    }
    
    return null;
  }

  /// Converts LatLng to a human-readable address.
  Future<String?> getAddressFromLatLng(LatLng location) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        // Construct a readable address string, handling potential nulls
        return [p.street, p.locality, p.postalCode, p.country]
            .where((s) => s != null && s.isNotEmpty)
            .join(', ');
      }
    } catch (e) {
      debugPrint('Error getting address from coordinates: $e');
      _error = 'Could not determine address for the selected location.';
      notifyListeners();
    }
    return null;
  }

  /// Moves the camera to the user's current location.
  Future<void> centerOnCurrentLocation() async {
    try {
      // First, get the most up-to-date location.
      await getCurrentLocation();

      // Then, animate the camera to that location.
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

  /// Clear search results
  void clearSearch() {
    _searchQuery = '';
    _predictions = [];
    _searchResults = [];
    _error = null;
    notifyListeners();
  }
  
  /// Clean up resources when the provider is disposed
  @override
  void dispose() {
    _locationUpdateTimer?.cancel();
    _mapController?.dispose();
    // Don't call dispose() on Places SDK as it's not supported
    super.dispose();
  }
}
