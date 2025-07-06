import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:uuid/uuid.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/widgets/report_option_button.dart';
import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

import 'package:geolocator/geolocator.dart';

import 'package:lori/app/domain/models/report.dart';
import 'package:lori/app/presentation/providers/report_provider.dart';

class SuspiciousReportScreen extends StatefulWidget {
  const SuspiciousReportScreen({super.key});

  @override
  State<SuspiciousReportScreen> createState() => _SuspiciousReportScreenState();
}

class _SuspiciousReportScreenState extends State<SuspiciousReportScreen> {
  final List<String> _selectedOptions = [];
  final TextEditingController _briefDescController = TextEditingController();
  final TextEditingController _detailedDescController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  DateTime _selectedDateTime = DateTime.now();
  bool _isRightNow = true;
  final FocusNode _locationFocusNode = FocusNode();
  Timer? _debounceTimer;
  bool _isSubmitting = false;
  bool _isSelectingLocation = false;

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
    _locationController.text = 'Near ${locationProvider.latitude.toStringAsFixed(4)}, ${locationProvider.longitude.toStringAsFixed(4)}';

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
    _briefDescController.dispose();
    _detailedDescController.dispose();
    _locationController.dispose();
    _locationFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                  
                  // Brief Description
                  const Text(
                    'Brief Description',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _briefDescController,
                    decoration: const InputDecoration(
                      hintText: 'Summarize the incident',
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  
                  // Detailed Description
                  const Text(
                    'Detailed Description',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _detailedDescController,
                    decoration: const InputDecoration(
                      hintText: 'Provide full details here, including any identifying features',
                    ),
                    maxLines: 4,
                  ),
                ],
              ),
            ),

            const Divider(color: AppColors.divider),

            // Location & Time section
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
                  
                  // Incident Location
                  const Text(
                    'Incident Location',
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
                              hintText: 'e.g., 123 Main St, Apt 4A',
                              prefixIcon: Icon(Icons.location_on_outlined, color: AppColors.secondaryText),
                            ),
                          ),
                          if (locationProvider.searchResults.isNotEmpty)
                            Container(
                              height: 200,
                              decoration: BoxDecoration(
                                color: AppColors.buttonBackground,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                itemCount: locationProvider.searchResults.length,
                                itemBuilder: (context, index) {
                                  final result = locationProvider.searchResults[index];
                                  return ListTile(
                                    title: Text(
                                      result['description'] ?? 'No description',
                                      style: const TextStyle(color: AppColors.secondaryText),
                                    ),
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
                  
                  // Approximate Time
                  const Text(
                    'Approximate Time',
                    style: TextStyle(
                      fontSize: 14,
                      color: AppColors.secondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    title: const Text("Right now"),
                    value: _isRightNow,
                    onChanged: (bool? value) {
                      setState(() {
                        _isRightNow = value!;
                        if (_isRightNow) {
                          _selectedDateTime = DateTime.now();
                        }
                      });
                    },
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
    );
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

  void _onSearchResultSelected(dynamic prediction) {
    final provider = Provider.of<LocationProvider>(context, listen: false);

    _isSelectingLocation = true;

    if (prediction is Map<String, dynamic>) {
      provider.selectSearchResult2(prediction);
      _locationController.text = prediction['description'] ?? '';
    } else {
      try {
        provider.selectSearchResult(prediction);
        _locationController.text = prediction.description;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Error accessing location details')),
          );
        }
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

    if (_briefDescController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide a brief description')),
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
          desiredAccuracy: LocationAccuracy.high);

      final newReport = Report(
        id: const Uuid().v4(),
        type: ReportType.suspicious,
        title: _briefDescController.text,
        description: _detailedDescController.text,
        location: _locationController.text,
        timestamp: _selectedDateTime,
        status: ReportStatus.pending,
        categories: _selectedOptions,
        reportTo: 'lori',
        personInvolved: null,
        incidentLatitude: locationProvider.latitude,
        incidentLongitude: locationProvider.longitude,
        additionalDetails: {
          'filing_latitude': position.latitude,
          'filing_longitude': position.longitude,
        },
      );

      final submittedReport = await reportProvider.submitReport(newReport);

      if (mounted) {
        if (submittedReport != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Report submitted successfully!')),
          );

          _briefDescController.clear();
          _detailedDescController.clear();
          setState(() {
            _selectedOptions.clear();
            _selectedOptionsMap.updateAll((key, value) => false);
          });

          // Navigate back to the main page
          Navigator.pop(context);
        } else {
          // The provider already printed the error, so we just show a generic message
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to submit report. Please try again.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('An unexpected error occurred: ${e.toString()}')),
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
