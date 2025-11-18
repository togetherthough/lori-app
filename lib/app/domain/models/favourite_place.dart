import 'package:google_maps_flutter/google_maps_flutter.dart';

class FavouritePlace {
  final String id;
  final String userId;
  final String name;
  final String? address;
  final LatLng? location;
  final DateTime createdAt;

  FavouritePlace({
    required this.id,
    required this.userId,
    required this.name,
    this.address,
    this.location,
    required this.createdAt,
  });

  factory FavouritePlace.fromJson(Map<String, dynamic> json) {
    LatLng? location;
    if (json['location'] != null) {
      // Assuming PostGIS format 'POINT(lng lat)'
      final pointString = json['location'] as String;
      final stripped = pointString.replaceAll('POINT(', '').replaceAll(')', '');
      final parts = stripped.split(' ');
      if (parts.length == 2) {
        final lng = double.tryParse(parts[0]);
        final lat = double.tryParse(parts[1]);
        if (lat != null && lng != null) {
          location = LatLng(lat, lng);
        }
      }
    }

    return FavouritePlace(
      id: json['id'],
      userId: json['user_id'],
      name: json['name'],
      address: json['address'],
      location: location,
      createdAt: DateTime.parse(json['created_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'name': name,
      'address': address,
      'location': location != null
          ? 'POINT(${location!.longitude} ${location!.latitude})'
          : null,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
