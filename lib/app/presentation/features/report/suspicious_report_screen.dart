import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:lori/app/data/services/report_service.dart';
import 'package:lori/app/domain/models/suspicious_activity_report.dart';
import 'package:uuid/uuid.dart';
import 'package:lori/app/presentation/core/theme/app_colors.dart';
import 'package:lori/app/presentation/providers/location_provider.dart';
import 'package:lori/app/presentation/widgets/report_option_button.dart';
import 'dart:async';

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
  final TextEditingController _timeController = TextEditingController();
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
    // Set current time as default
    _timeController.text = _getCurrentTimeString();
    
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
    _timeController.dispose();
    _locationFocusNode.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }
  
  String _getCurrentTimeString() {
    final now = DateTime.now();
    final hour = now.hour > 12 ? now.hour - 12 : now.hour;
    final period = now.hour >= 12 ? 'PM' : 'AM';
    final minute = now.minute.toString().padLeft(2, '0');
    final month = _getMonthName(now.month);
    return '$hour:$minute $period, $month ${now.day}${_getDaySuffix(now.day)}';
  }
  
  String _getMonthName(int month) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return months[month - 1];
  }
  
  String _getDaySuffix(int day) {
    if (day >= 11 && day <= 13) {
      return 'th';
    }
    switch (day % 10) {
      case 1:
        return 'st';
      case 2:
        return 'nd';
      case 3:
        return 'rd';
      default:
        return 'th';
    }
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
                  TextField(
                    controller: _timeController,
                    style: const TextStyle(color: AppColors.secondaryText),
                    decoration: const InputDecoration(
                      hintText: 'e.g., 2:30 PM, January 15th',
                      prefixIcon: Icon(Icons.access_time, color: AppColors.secondaryText),
                    ),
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
      final locationProvider =
          Provider.of<LocationProvider>(context, listen: false);
      final reportService = ReportService();

      final report = SuspiciousActivityReport(
        id: const Uuid().v4(),
        timestamp: DateTime.now(),
        location: LatLng(locationProvider.latitude, locationProvider.longitude),
        userId: 'user_placeholder_id', // Placeholder as requested
        activityType: _selectedOptions.join(', '),
        reportDetails:
            'Brief: ${_briefDescController.text}\n\nDetailed: ${_detailedDescController.text}',
      );

      await reportService.saveReport(report);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Report submitted successfully'),
            backgroundColor: AppColors.green,
          ),
        );
        // Also update the map with the new marker
        Provider.of<LocationProvider>(context, listen: false).loadSuspiciousReports();
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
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
