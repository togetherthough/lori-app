import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/widgets/report_option_button.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';

import 'package:geolocator/geolocator.dart';

import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/widgets/emergency_type_option.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class SuspiciousReportScreen extends StatefulWidget {
  const SuspiciousReportScreen({super.key});

  @override
  State<SuspiciousReportScreen> createState() => _SuspiciousReportScreenState();
}

class _SuspiciousReportScreenState extends State<SuspiciousReportScreen> {
  final List<String> _selectedOptions = [];
  final TextEditingController _descriptionController = TextEditingController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  String? _selectedAddress;

  DateTime _selectedDateTime = DateTime.now();
  bool _isRightNow = true;
  Timer? _debounceTimer;
  bool _isSubmitting = false;
  String _selectedPersonRole = '';

  Future<void> _selectDateTime(BuildContext context) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),

    );

    if (pickedDate != null) {
      final TimeOfDay? pickedTime = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(_selectedDateTime),

      );

      if (pickedTime != null) {
        setState(() {
          _selectedDateTime = DateTime(
            pickedDate.year,
            pickedDate.month,
            pickedDate.day,
            pickedTime.hour,
            pickedTime.minute,
          );
        });
      }
    }
  }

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

  final Map<String, bool> _selectedOptionsMap = {
    'Suspicious Person': false,
    'Suspicious Vehicle': false,
    'Being Followed': false,
    'Drunkenness': false,
    'Fight': false,
    'Screams': false,
    'Gunshots': false,
  };

  @override
  void initState() {
    super.initState();
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);

    // Set current location as default
    _selectedLocation = LatLng(locationProvider.latitude, locationProvider.longitude);
    _searchController.text = 'Near ${locationProvider.latitude.toStringAsFixed(4)}, ${locationProvider.longitude.toStringAsFixed(4)}';
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
      appBar: AppBar(
        title: const Text('Report Suspicious Activity'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // What Happened section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What Happened?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Option buttons in a wrap layout
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ReportOptionButton(
                        text: 'Suspicious Person',
                        icon: Icons.person_outline,
                        isSelected: _selectedOptionsMap['Suspicious Person']!,
                        onTap: () => _toggleOption('Suspicious Person'),
                      ),
                      ReportOptionButton(
                        text: 'Suspicious Vehicle',
                        icon: Icons.directions_car_outlined,
                        isSelected: _selectedOptionsMap['Suspicious Vehicle']!,
                        onTap: () => _toggleOption('Suspicious Vehicle'),
                      ),
                      ReportOptionButton(
                        text: 'Being Followed',
                        icon: Icons.follow_the_signs_outlined,
                        isSelected: _selectedOptionsMap['Being Followed']!,
                        onTap: () => _toggleOption('Being Followed'),
                      ),
                      ReportOptionButton(
                        text: 'Drunkenness',
                        icon: Icons.no_drinks,
                        isSelected: _selectedOptionsMap['Drunkenness']!,
                        onTap: () => _toggleOption('Drunkenness'),
                      ),
                      ReportOptionButton(
                        text: 'Fight',
                        icon: Icons.sports_kabaddi,
                        isSelected: _selectedOptionsMap['Fight']!,
                        onTap: () => _toggleOption('Fight'),
                      ),
                      ReportOptionButton(
                        text: 'Screams',
                        icon: Icons.record_voice_over,
                        isSelected: _selectedOptionsMap['Screams']!,
                        onTap: () => _toggleOption('Screams'),
                      ),
                      ReportOptionButton(
                        text: 'Gunshots',
                        icon: Icons.gps_fixed,
                        isSelected: _selectedOptionsMap['Gunshots']!,
                        onTap: () => _toggleOption('Gunshots'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Your Report Details section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your Report Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Description
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      hintText: 'Provide as much detail as possible',
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Person Involved',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.person,
                        label: 'I was involved',
                        isSelected: _selectedPersonRole == 'Victim',
                        onTap: () => _selectPersonRole('Victim'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.visibility,
                        label: 'I saw it happen',
                        isSelected: _selectedPersonRole == 'Witness',
                        onTap: () => _selectPersonRole('Witness'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.question_mark,
                        label: 'Other',
                        isSelected: _selectedPersonRole == 'Other',
                        onTap: () => _selectPersonRole('Other'),
                      ),
                    ],
                  ),
                ],
              ),
            ),



            const Divider(color: AppColors.divider),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'When did it happen?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Happened right now',
                        style: TextStyle(fontSize: 16, color: AppColors.mainText),
                      ),
                      Switch(
                        value: _isRightNow,
                        onChanged: (value) {
                          setState(() {
                            _isRightNow = value;
                          });
                        },
                        activeColor: AppColors.primary,
                      ),
                    ],
                  ),
                  if (!_isRightNow) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Date: ${_selectedDateTime.toLocal().toString().split(' ')[0]}',
                              style: const TextStyle(fontSize: 16, color: AppColors.mainText),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Time: ${TimeOfDay.fromDateTime(_selectedDateTime).format(context)}',
                              style: const TextStyle(fontSize: 16, color: AppColors.mainText),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton(
                              onPressed: () => _selectDateTime(context),
                              child: const Text('Change Date & Time'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Divider(color: AppColors.divider),

            // Location section
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Where did it happen?',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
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
                      final placeId = selection['place_id'];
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
                  SizedBox(
                    height: 300,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        GoogleMap(
                          initialCameraPosition: CameraPosition(
                            target: _selectedLocation ?? const LatLng(0, 0),
                            zoom: 15,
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
                ],
              ),
            ),

            // Submit button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.buttonBackground,
                    foregroundColor: AppColors.mainText,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: AppColors.mainText)
                      : const Text('Submit Report'),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  void _selectPersonRole(String role) {
    setState(() {
      _selectedPersonRole = role;
    });
  }

  void _toggleOption(String option) {
    setState(() {
      _selectedOptionsMap[option] = !_selectedOptionsMap[option]!;
      if (_selectedOptionsMap[option]!) {
        _selectedOptions.add(option);
      } else {
        _selectedOptions.remove(option);
      }
    });
  }

  void _handleSubmit() async {
    // Validate form
    if (_selectedOptions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one option')),
      );
      return;
    }

    if (_descriptionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a description')),
      );
      return;
    }

    if (_selectedPersonRole.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the role of the person involved')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);

      // Get current location for filing the report
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final newReport = Report(
        id: const Uuid().v4(),
        type: ReportType.suspicious,
        description: _descriptionController.text.trim(),
        location: _selectedAddress ?? _searchController.text,
        incidentLatitude: _selectedLocation?.latitude ?? locationProvider.latitude,
        incidentLongitude: _selectedLocation?.longitude ?? locationProvider.longitude,
        filingLatitude: position.latitude, // The actual GPS location of the device
        filingLongitude: position.longitude, // The actual GPS location of the device
        timestamp: DateTime.now(),
        event_timestamp: _isRightNow ? DateTime.now() : _selectedDateTime,
        status: ReportStatus.pending,
        categories: _selectedOptions,
        reportTo: 'lori',
        personInvolved: _selectedPersonRole,
      );

      await reportProvider.submitReport(newReport);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted successfully!'),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Submission Error: ${e.toString()}'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }
}
