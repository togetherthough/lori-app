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

class EmergencyReportScreen extends StatefulWidget {
  const EmergencyReportScreen({super.key});

  @override
  State<EmergencyReportScreen> createState() => _EmergencyReportScreenState();
}

class _EmergencyReportScreenState extends State<EmergencyReportScreen> {
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  String _selectedEmergencyType = '';
  String _selectedPersonRole = '';
  String _selectedAgency = '';
  bool _isSubmitting = false;

  DateTime _selectedDateTime = DateTime.now();
  bool _isRightNow = true;
  final FocusNode _locationFocusNode = FocusNode();
  Timer? _debounceTimer;
  bool _isSelectingLocation = false;

  @override
  void initState() {
    super.initState();
    final locationProvider = Provider.of<LocationProvider>(context, listen: false);

    _locationController.text =
        'Near ${locationProvider.latitude.toStringAsFixed(4)}, ${locationProvider.longitude.toStringAsFixed(4)}';

    _locationFocusNode.addListener(() {
      if (_locationFocusNode.hasFocus) {
        _locationController.clear();
      }
    });

    _locationController.addListener(() {
      if (!_isSelectingLocation) {
        _onSearchChanged(_locationController.text);
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _locationController.dispose();
    _locationFocusNode.dispose();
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
                    'Location & Time',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.mainText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Location',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Consumer<LocationProvider>(
                    builder: (context, locationProvider, child) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextField(
                            controller: _locationController,
                            focusNode: _locationFocusNode,
                            style: const TextStyle(color: AppColors.secondaryText),
                            decoration: const InputDecoration(
                              hintText: 'Search for a location',
                              prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.secondaryText),
                            ),
                          ),
                          if (locationProvider.searchResults.isNotEmpty)
                            SizedBox(
                              height: 200,
                              child: ListView.builder(
                                itemCount: locationProvider.searchResults.length,
                                itemBuilder: (context, index) {
                                  final result = locationProvider.searchResults[index];
                                  return ListTile(
                                    title: Text(result['description'] ?? 'No description'),
                                    onTap: () {
                                      _onSearchResultSelected(result);
                                    },
                                  );
                                },
                              ),
                            ),
                        ],
                      );
                    },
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

  void _onSearchChanged(String query) {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (query.isNotEmpty) {
        Provider.of<LocationProvider>(context, listen: false).searchPlace(query);
      } else {
        Provider.of<LocationProvider>(context, listen: false).clearSearch();
      }
    });
  }

  void _onSearchResultSelected(Map<String, dynamic> prediction) {
    final provider = Provider.of<LocationProvider>(context, listen: false);

    _isSelectingLocation = true;

    try {
      provider.selectSearchResult2(prediction);
      _locationController.text = prediction['description'] ?? '';
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error accessing location details')),
        );
      }
    }

    provider.clearSearch();
    FocusScope.of(context).unfocus();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _isSelectingLocation = false;
      }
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
        location: _locationController.text,
        incidentLatitude: locationProvider.latitude,
        incidentLongitude: locationProvider.longitude,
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
