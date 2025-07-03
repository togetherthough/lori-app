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
        myLocationButtonEnabled: true,
        zoomControlsEnabled: true,
        mapToolbarEnabled: true,
        compassEnabled: true,
        onMapCreated: onMapCreated,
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
      final lat = marker['latitude'] as double;
      final lng = marker['longitude'] as double;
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
        position: LatLng(lat, lng),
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
              position: LatLng(lat, lng),
            ));
          }
        },
      ));
    }
    
    return result;
  }
}
