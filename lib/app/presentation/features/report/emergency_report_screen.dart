import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';
import 'package:lori/app/presentation/widgets/emergency_type_option.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class EmergencyReportScreen extends StatefulWidget {
  const EmergencyReportScreen({super.key});

  @override
  State<EmergencyReportScreen> createState() => _EmergencyReportScreenState();
}

class _EmergencyReportScreenState extends State<EmergencyReportScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();

  GoogleMapController? _mapController;
  LatLng? _selectedLocation;
  String? _selectedAddress;

  String _selectedEmergencyType = '';
  String _selectedPersonRole = '';
  String _selectedAgency = '';
  bool _isSubmitting = false;

  DateTime _selectedDateTime = DateTime.now();
  bool _isRightNow = true;
  Timer? _debounceTimer;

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

  @override
  void initState() {
    super.initState();
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);

    _selectedLocation = LatLng(locationProvider.latitude, locationProvider.longitude);
    _searchController.text =
        'Near ${locationProvider.latitude.toStringAsFixed(4)}, ${locationProvider.longitude.toStringAsFixed(4)}';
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
        title: const Text('Report Emergency'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Emergency Type',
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
                        icon: Icons.medical_services,
                        label: 'Medical',
                        isSelected: _selectedEmergencyType == 'Medical',
                        onTap: () => _selectEmergencyType('Medical'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.local_police,
                        label: 'Police',
                        isSelected: _selectedEmergencyType == 'Police',
                        onTap: () => _selectEmergencyType('Police'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.car_crash,
                        label: 'Crash',
                        isSelected: _selectedEmergencyType == 'Crash',
                        onTap: () => _selectEmergencyType('Crash'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.warning_amber,
                        label: 'Other',
                        isSelected: _selectedEmergencyType == 'Other',
                        onTap: () => _selectEmergencyType('Other'),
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
                    'Your Report Details',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _descriptionController,
                    decoration: const InputDecoration(
                      hintText: 'Provide a brief description of the emergency',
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
                            target: _selectedLocation ?? const LatLng(37.7749, -122.4194),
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
                  CheckboxListTile(
                    title: const Text("Right now", style: TextStyle(color: AppColors.secondaryText)),
                    value: _isRightNow,
                    onChanged: (bool? value) {
                      setState(() {
                        _isRightNow = value!;
                        if (_isRightNow) {
                          _selectedDateTime = DateTime.now();
                        }
                      });
                    },
                    activeColor: AppColors.secondaryText,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (!_isRightNow)
                    Column(
                      children: [
                        CalendarDatePicker(
                          initialDate: _selectedDateTime,
                          firstDate: DateTime(2020),
                          lastDate: DateTime.now(),
                          onDateChanged: (newDate) {
                            setState(() {
                              _selectedDateTime = DateTime(
                                newDate.year,
                                newDate.month,
                                newDate.day,
                                _selectedDateTime.hour,
                                _selectedDateTime.minute,
                              );
                            });
                          },
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Time: ', style: TextStyle(fontSize: 16)),
                            SizedBox(
                              width: 70,
                              height: 150,
                              child: CupertinoPicker(
                                itemExtent: 40,
                                scrollController: FixedExtentScrollController(initialItem: _selectedDateTime.hour),
                                onSelectedItemChanged: (int hour) {
                                  setState(() {
                                    _selectedDateTime = DateTime(
                                      _selectedDateTime.year,
                                      _selectedDateTime.month,
                                      _selectedDateTime.day,
                                      hour,
                                      _selectedDateTime.minute,
                                    );
                                  });
                                },
                                children: List<Widget>.generate(24, (int index) {
                                  return Center(child: Text(index.toString().padLeft(2, '0')));
                                }),
                              ),
                            ),
                            const Text(':', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                            SizedBox(
                              width: 70,
                              height: 150,
                              child: CupertinoPicker(
                                itemExtent: 40,
                                scrollController: FixedExtentScrollController(initialItem: _selectedDateTime.minute ~/ 15),
                                onSelectedItemChanged: (int index) {
                                  setState(() {
                                    _selectedDateTime = DateTime(
                                      _selectedDateTime.year,
                                      _selectedDateTime.month,
                                      _selectedDateTime.day,
                                      _selectedDateTime.hour,
                                      index * 15,
                                    );
                                  });
                                },
                                children: List<Widget>.generate(4, (int index) {
                                  return Center(child: Text((index * 15).toString().padLeft(2, '0')));
                                }),
                              ),
                            ),
                          ],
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
                    'Person Involved',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.person_search,
                        label: 'Victim',
                        isSelected: _selectedPersonRole == 'Victim',
                        onTap: () => _selectPersonRole('Victim'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.visibility,
                        label: 'Witness',
                        isSelected: _selectedPersonRole == 'Witness',
                        onTap: () => _selectPersonRole('Witness'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.help_outline,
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
                    'Report To',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    childAspectRatio: 1.2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    children: [
                      EmergencyTypeOption(
                        icon: Icons.local_police,
                        label: 'Police',
                        isSelected: _selectedAgency == 'Police',
                        onTap: () => _selectAgency('Police'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.local_fire_department,
                        label: 'Fire Dept',
                        isSelected: _selectedAgency == 'Fire Dept',
                        onTap: () => _selectAgency('Fire Dept'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.medical_services,
                        label: 'Medical',
                        isSelected: _selectedAgency == 'Medical',
                        onTap: () => _selectAgency('Medical'),
                      ),
                      EmergencyTypeOption(
                        icon: Icons.location_city,
                        label: 'City Services',
                        isSelected: _selectedAgency == 'City Services',
                        onTap: () => _selectAgency('City Services'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.emergency,
                    foregroundColor: Colors.white,
                  ),
                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Submit Emergency Report'),
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }

  void _selectEmergencyType(String type) {
    setState(() {
      _selectedEmergencyType = type;
    });
  }

  void _selectPersonRole(String role) {
    setState(() {
      _selectedPersonRole = role;
    });
  }

  void _selectAgency(String agency) {
    setState(() {
      _selectedAgency = agency;
    });
  }



  void _handleSubmit() async {
    debugPrint('[_handleSubmit] Emergency report submission started.');
    if (_selectedEmergencyType.isEmpty) {
      debugPrint('[_handleSubmit] Validation failed: Emergency type not selected.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an emergency type')),
      );
      return;
    }

    if (_descriptionController.text.isEmpty) {
      debugPrint('[_handleSubmit] Validation failed: Description is empty.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a description')),
      );
      return;
    }

    if (_selectedPersonRole.isEmpty) {
      debugPrint('[_handleSubmit] Validation failed: Person role not selected.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the role of the person involved')),
      );
      return;
    }

    if (_selectedAgency.isEmpty) {
      debugPrint('[_handleSubmit] Validation failed: Agency not selected.');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an agency to report to')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final reportProvider = Provider.of<ReportProvider>(context, listen: false);
      final locationProvider = Provider.of<LocationProvider>(context, listen: false);

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      debugPrint('[_handleSubmit] All validations passed. Creating report object.');
      final newReport = Report(
        id: const Uuid().v4(),
        type: ReportType.emergency,
        description: _descriptionController.text.trim(),
        location: _selectedAddress ?? _searchController.text,
        incidentLatitude: _selectedLocation?.latitude ?? locationProvider.latitude,
        incidentLongitude: _selectedLocation?.longitude ?? locationProvider.longitude,
        filingLatitude: position.latitude,
        filingLongitude: position.longitude,
        timestamp: DateTime.now(),
        event_timestamp: _isRightNow ? DateTime.now() : _selectedDateTime,
        status: ReportStatus.pending,
        categories: [_selectedEmergencyType],
        personInvolved: _selectedPersonRole,
        reportTo: _selectedAgency,
      );

      debugPrint('[_handleSubmit] Report object created: ${newReport.toJson()}');
      await reportProvider.submitReport(newReport);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Emergency report submitted successfully'),
            backgroundColor: AppColors.emergency,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      debugPrint('[_handleSubmit] An error occurred: $e');
      debugPrint(stackTrace.toString());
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
