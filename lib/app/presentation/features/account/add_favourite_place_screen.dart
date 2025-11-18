import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lori/app/domain/models/favourite_place.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/favourite_place_provider.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

class AddFavouritePlaceScreen extends StatefulWidget {
  const AddFavouritePlaceScreen({super.key});

  @override
  State<AddFavouritePlaceScreen> createState() => _AddFavouritePlaceScreenState();
}

class _AddFavouritePlaceScreenState extends State<AddFavouritePlaceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  String? _selectedAddress;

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

  // Default camera position (e.g., center of a country or a default city)
  static const LatLng _initialCameraPosition = LatLng(37.7749, -122.4194);

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _savePlace() {
    if (_formKey.currentState!.validate()) {
      if (_selectedLocation == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a location from the search results.')),
        );
        return;
      }
      
      final provider = Provider.of<FavouritePlaceProvider>(context, listen: false);
      final newPlace = FavouritePlace(
        id: const Uuid().v4(),
        userId: '', // Will be set by the repository
        name: _nameController.text,
        address: _selectedAddress,
        location: _selectedLocation,
        createdAt: DateTime.now(),
      );
      provider.addFavouritePlace(newPlace);
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = Provider.of<LocationProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Favourite Place'),
        backgroundColor: AppColors.primary,
      ),
      body: GestureDetector(
        onTap: () {
          FocusScope.of(context).unfocus();
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                RawAutocomplete<Map<String, dynamic>>(
                  textEditingController: _searchController,
                  focusNode: _searchFocusNode,
                  displayStringForOption: (option) => option['description'] ?? '',
                  optionsBuilder: (TextEditingValue textEditingValue) async {
                    if (textEditingValue.text.isEmpty) {
                      Provider.of<LocationProvider>(context, listen: false).clearSearch();
                      return const Iterable<Map<String, dynamic>>.empty();
                    }
                    final provider = Provider.of<LocationProvider>(context, listen: false);
                    await provider.searchPlace(textEditingValue.text);
                    return provider.searchResults;
                  },
                  onSelected: (Map<String, dynamic> selection) async {
                    final provider = Provider.of<LocationProvider>(context, listen: false);
                    final placeId = selection['place_id'] as String?;
                    if (placeId == null) return;

                    final details = await provider.getPlaceDetails(placeId);
                    if (details != null && mounted) {
                      setState(() {
                        _selectedLocation = details['location'];
                        _selectedAddress = details['address'];
                        _searchController.text = selection['description'] ?? 'Unknown Location';
                      });
                      _mapController?.animateCamera(
                        CameraUpdate.newLatLngZoom(_selectedLocation!, 15),
                      );
                    }
                    _searchFocusNode.unfocus();
                  },
                  fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                    return TextFormField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: const InputDecoration(labelText: 'Search for a location'),
                    );
                  },
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        child: SizedBox(
                          height: 200.0,
                          child: ListView.builder(
                            padding: EdgeInsets.zero,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final option = options.elementAt(index);
                              return ListTile(
                                title: Text(option['description'] ?? ''),
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      GoogleMap(
                        initialCameraPosition: const CameraPosition(
                          target: _initialCameraPosition,
                          zoom: 12,
                        ),
                        onMapCreated: (controller) {
                          _mapController = controller;
                          _mapController?.setMapStyle(_darkMapStyle);
                        },
                        onCameraMove: (position) {
                          _selectedLocation = position.target;
                        },
                        myLocationButtonEnabled: false,
                        myLocationEnabled: true,
                        zoomControlsEnabled: false,
                      ),
                      const Icon(Icons.location_pin, color: AppColors.primary, size: 50),
                      Positioned(
                        right: 16,
                        bottom: 80,
                        child: Column(
                          children: [
                            FloatingActionButton(
                              heroTag: 'zoomIn',
                              mini: true,
                              backgroundColor: AppColors.secondary,
                              onPressed: () {
                                _mapController?.animateCamera(CameraUpdate.zoomIn());
                              },
                              child: const Icon(Icons.add, color: Colors.white),
                            ),
                            const SizedBox(height: 8),
                            FloatingActionButton(
                              heroTag: 'zoomOut',
                              mini: true,
                              backgroundColor: AppColors.secondary,
                              onPressed: () {
                                _mapController?.animateCamera(CameraUpdate.zoomOut());
                              },
                              child: const Icon(Icons.remove, color: Colors.white),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 16,
                        bottom: 16,
                        child: FloatingActionButton(
                          heroTag: 'myLocation',
                          mini: true,
                          backgroundColor: AppColors.secondary,
                          onPressed: () async {
                            final locationProvider = Provider.of<LocationProvider>(context, listen: false);
                            await locationProvider.getCurrentLocation();
                            final latLng = LatLng(locationProvider.latitude, locationProvider.longitude);
                            _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
                          },
                          child: const Icon(Icons.my_location, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    if (_selectedLocation == null) return;
                    final provider = Provider.of<LocationProvider>(context, listen: false);
                    final address = await provider.getAddressFromLatLng(_selectedLocation!);
                    if (mounted) {
                      setState(() {
                        _selectedAddress = address;
                        _searchController.text = _selectedAddress ?? 'Unknown Location';
                      });
                    }
                  },
                  child: const Text('Confirm Location'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _savePlace,
                  child: const Text('Save Place'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
