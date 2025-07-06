import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lori/app/presentation/widgets/map_placeholder.dart';

/// A platform-aware map widget that uses Google Maps on supported platforms
/// and falls back to a placeholder on unsupported platforms like Windows
class PlatformMap extends StatelessWidget {
  final double latitude;
  final double longitude;
  final List<Map<String, dynamic>>? markers;
  final Function(LatLng)? onMapTap;
  final Function(Marker)? onMarkerTap;
  final Function(GoogleMapController)? onMapCreated;

  const PlatformMap({
    super.key,
    required this.latitude,
    required this.longitude,
    this.markers,
    this.onMapTap,
    this.onMarkerTap,
    this.onMapCreated,
  });

  // Dark mode map style JSON string
  static const String _darkMapStyle = '''[
    {
      "elementType": "geometry",
      "stylers": [{
        "color": "#242f3e"
      }]
    },
    {
      "elementType": "labels.text.stroke",
      "stylers": [{
        "color": "#242f3e"
      }]
    },
    {
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#746855"
      }]
    },
    {
      "featureType": "administrative.locality",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#d59563"
      }]
    },
    {
      "featureType": "poi",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#d59563"
      }]
    },
    {
      "featureType": "poi.park",
      "elementType": "geometry",
      "stylers": [{
        "color": "#263c3f"
      }]
    },
    {
      "featureType": "poi.park",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#6b9a76"
      }]
    },
    {
      "featureType": "road",
      "elementType": "geometry",
      "stylers": [{
        "color": "#38414e"
      }]
    },
    {
      "featureType": "road",
      "elementType": "geometry.stroke",
      "stylers": [{
        "color": "#212a37"
      }]
    },
    {
      "featureType": "road",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#9ca5b3"
      }]
    },
    {
      "featureType": "road.highway",
      "elementType": "geometry",
      "stylers": [{
        "color": "#746855"
      }]
    },
    {
      "featureType": "road.highway",
      "elementType": "geometry.stroke",
      "stylers": [{
        "color": "#1f2835"
      }]
    },
    {
      "featureType": "road.highway",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#f3d19c"
      }]
    },
    {
      "featureType": "transit",
      "elementType": "geometry",
      "stylers": [{
        "color": "#2f3948"
      }]
    },
    {
      "featureType": "transit.station",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#d59563"
      }]
    },
    {
      "featureType": "water",
      "elementType": "geometry",
      "stylers": [{
        "color": "#17263c"
      }]
    },
    {
      "featureType": "water",
      "elementType": "labels.text.fill",
      "stylers": [{
        "color": "#515c6d"
      }]
    },
    {
      "featureType": "water",
      "elementType": "labels.text.stroke",
      "stylers": [{
        "color": "#17263c"
      }]
    }
  ]''';

  @override
  Widget build(BuildContext context) {
    // Check if the current platform is supported by Google Maps
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.android || 
        defaultTargetPlatform == TargetPlatform.iOS) {
      // Use real Google Maps on supported platforms
      return GoogleMap(
        initialCameraPosition: CameraPosition(
          target: LatLng(latitude, longitude),
          zoom: 15.0,
        ),
        markers: _buildGoogleMapMarkers(),
        myLocationEnabled: true,
        myLocationButtonEnabled: false,
        zoomControlsEnabled: false,
        mapToolbarEnabled: true,
        compassEnabled: true,
        onMapCreated: (GoogleMapController controller) {
          // Apply dark mode style as soon as the map is created
          controller.setMapStyle(_darkMapStyle);
          // Call the original onMapCreated callback if provided
          if (onMapCreated != null) {
            onMapCreated!(controller);
          }
        },
        onTap: onMapTap,
      );
    } else {
      // Use placeholder map on unsupported platforms like Windows
      return MapPlaceholder(
        latitude: latitude,
        longitude: longitude,
        markers: markers,
      );
    }
  }

  /// Build Google Maps markers from marker data
  Set<Marker> _buildGoogleMapMarkers() {
    if (markers == null) {
      // Just add current location marker
      return {
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(latitude, longitude),
          infoWindow: const InfoWindow(title: 'Current Location'),
        )
      };
    }

    final Set<Marker> result = {};
    
    // Add current location marker
    result.add(Marker(
      markerId: const MarkerId('current_location'),
      position: LatLng(latitude, longitude),
      infoWindow: const InfoWindow(title: 'Current Location'),
      icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
    ));
    
    // Add all other markers
    for (final marker in markers!) {
      final id = marker['id']?.toString() ?? UniqueKey().toString();

      // Safely parse coordinates to prevent crashes from bad data
      final dynamic latVal = marker['latitude'];
      final dynamic lngVal = marker['longitude'];

      if (latVal is double && lngVal is double) {
        final title = marker['title'] as String?;
        final snippet = marker['snippet'] as String?;
        final type = marker['type'] as String?;

        // Determine marker color based on type
        BitmapDescriptor icon;
        switch (type) {
          case 'emergency':
            icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
            break;
          case 'suspicious':
            icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
            break;
          case 'resolved':
            icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
            break;
          default:
            icon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
        }

        result.add(Marker(
          markerId: MarkerId(id),
          position: LatLng(latVal, lngVal),
          infoWindow: InfoWindow(
            title: title ?? 'Marker',
            snippet: snippet,
          ),
          icon: icon,
          onTap: () {
            if (onMarkerTap != null) {
              // We don't have a reference to the marker object here,
              // but we can construct one to pass to the callback
              onMarkerTap!(Marker(
                markerId: MarkerId(id),
                position: LatLng(latVal, lngVal),
              ));
            }
          },
        ));
      } else {
        debugPrint('Skipping marker with id "$id" due to invalid or null coordinates.');
        debugPrint('Problematic marker data: $marker');
      }
    }
    
    return result;
  }
}
