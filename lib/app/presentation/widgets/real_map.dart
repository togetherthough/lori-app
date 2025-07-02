import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// A real map implementation using Google Maps
class RealMap extends StatefulWidget {
  final double latitude;
  final double longitude;
  final List<Map<String, dynamic>>? markers;
  final Function(LatLng)? onMapTap;
  final Function(Marker)? onMarkerTap;
  
  const RealMap({
    super.key,
    required this.latitude,
    required this.longitude,
    this.markers,
    this.onMapTap,
    this.onMarkerTap,
  });

  @override
  State<RealMap> createState() => _RealMapState();
}

class _RealMapState extends State<RealMap> {
  final Completer<GoogleMapController> _controller = Completer<GoogleMapController>();
  final Map<String, Marker> _markerMap = {};
  BitmapDescriptor _emergencyMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
  BitmapDescriptor _suspiciousMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
  BitmapDescriptor _resolvedMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
  BitmapDescriptor _defaultMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
  
  @override
  void initState() {
    super.initState();
    _createMarkerIcons();
    _updateMarkers();
  }
  
  @override
  void didUpdateWidget(RealMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.markers != widget.markers ||
        oldWidget.latitude != widget.latitude ||
        oldWidget.longitude != widget.longitude) {
      _updateMarkers();
      _updateCameraPosition();
    }
  }
  
  /// Create custom marker icons
  Future<void> _createMarkerIcons() async {
    // In a real implementation, you would create custom marker icons here
    // For simplicity, we're using the default marker with different hues
    _emergencyMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
    _suspiciousMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
    _resolvedMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
    _defaultMarkerIcon = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure);
  }
  
  /// Update camera position to current location
  Future<void> _updateCameraPosition() async {
    if (!_controller.isCompleted) return;
    
    final GoogleMapController controller = await _controller.future;
    controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(
          target: LatLng(widget.latitude, widget.longitude),
          zoom: 15.0,
        ),
      ),
    );
  }
  
  /// Update markers based on props
  void _updateMarkers() {
    if (widget.markers == null) return;
    
    setState(() {
      _markerMap.clear();
      
      // Add user's current location marker
      _markerMap['current_location'] = Marker(
        markerId: const MarkerId('current_location'),
        position: LatLng(widget.latitude, widget.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        infoWindow: const InfoWindow(title: 'Current Location'),
      );
      
      // Add all other markers
      for (final markerData in widget.markers!) {
        final id = markerData['id']?.toString() ?? UniqueKey().toString();
        final lat = markerData['latitude'] as double;
        final lng = markerData['longitude'] as double;
        final title = markerData['title'] as String?;
        final snippet = markerData['snippet'] as String?;
        final type = markerData['type'] as String?;
        
        final marker = Marker(
          markerId: MarkerId(id),
          position: LatLng(lat, lng),
          icon: _getMarkerIcon(type),
          infoWindow: InfoWindow(
            title: title ?? 'Report',
            snippet: snippet,
          ),
          onTap: () {
            if (widget.onMarkerTap != null) {
              widget.onMarkerTap!(_markerMap[id]!);
            }
          },
        );
        
        _markerMap[id] = marker;
      }
    });
  }
  
  /// Get marker icon based on type
  BitmapDescriptor _getMarkerIcon(String? type) {
    if (type == null) return _defaultMarkerIcon;
    
    switch (type) {
      case 'emergency':
        return _emergencyMarkerIcon;
      case 'suspicious':
        return _suspiciousMarkerIcon;
      case 'resolved':
        return _resolvedMarkerIcon;
      default:
        return _defaultMarkerIcon;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(
        target: LatLng(widget.latitude, widget.longitude),
        zoom: 15.0,
      ),
      markers: Set<Marker>.of(_markerMap.values),
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      zoomControlsEnabled: true,
      mapToolbarEnabled: true,
      compassEnabled: true,
      onMapCreated: (GoogleMapController controller) {
        _controller.complete(controller);
      },
      onTap: (LatLng position) {
        if (widget.onMapTap != null) {
          widget.onMapTap!(position);
        }
      },
    );
  }
}
